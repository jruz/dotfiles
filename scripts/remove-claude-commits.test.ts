import { afterEach, describe, expect, test } from "bun:test";
import {
  chmodSync,
  existsSync,
  mkdtempSync,
  mkdirSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { delimiter, dirname, join } from "node:path";

const fixtures: string[] = [];

const readFixture = (path: string) => {
  try {
    return readFileSync(path);
  } catch (error: unknown) {
    throw new Error("failed to read test fixture", { cause: error });
  }
};

const removeFixture = (fixture: string) => {
  try {
    rmSync(fixture, { recursive: true, force: true });
  } catch (error: unknown) {
    throw new Error("failed to remove test fixture", { cause: error });
  }
};

afterEach(() => {
  fixtures.forEach(removeFixture);
  fixtures.length = 0;
});

const setup = (mode: "outside" | "dirty" | "clean" | "matches") => {
  try {
    const temporaryDirectory = tmpdir();
    const prefix = join(temporaryDirectory, "remove-claude-commits-test-");
    const root = mkdtempSync(prefix);
    fixtures.push(root);
    const bin = join(root, "bin");
    mkdirSync(bin);
    const callsFile = join(root, "calls");
    const filterFile = join(root, "filter");
    const git = join(bin, "git");
    const gitScript = `#!/bin/sh
printf '%s\\n' "$*" >> "$CALLS_FILE"
case "$*" in
  'rev-parse --is-inside-work-tree') [ "$MODE" != outside ] || exit 1; printf 'true\\n' ;;
  'status --porcelain') [ "$MODE" != dirty ] || printf ' M fixture\\n' ;;
  'log --format=%B---SEP--- --all')
    if [ "$MODE" = matches ]; then
      count=0
      [ ! -f "$COUNT_FILE" ] || count=$(cat "$COUNT_FILE")
      count=$((count + 1))
      printf '%s' "$count" > "$COUNT_FILE"
      [ "$count" -ne 1 ] || printf 'Co-Authored-By: Fixture <fixture@example.test>\\n'
    fi
    ;;
  'log --all --format=%h %s --grep=Co-Authored-By') printf 'abc123 fixture\\n' ;;
  *) exit 64 ;;
esac
`;
    writeFileSync(git, gitScript);
    chmodSync(git, 0o755);
    const filter = join(bin, "git-filter-repo");
    const filterScript = '#!/bin/sh\nprintf \'%s\\0\' "$@" > "$FILTER_FILE"\n';
    writeFileSync(filter, filterScript);
    chmodSync(filter, 0o755);
    return { bin, callsFile, filterFile, mode };
  } catch (error: unknown) {
    throw new Error("failed to create test fixture", { cause: error });
  }
};

const runCommand = (
  fixture: ReturnType<typeof setup>,
  args: readonly string[] = [],
) => {
  const executable = join(
    import.meta.dir,
    "../home/.local/bin/remove-claude-commits",
  );
  const root = dirname(fixture.callsFile);
  const countFile = join(root, "count");
  const bunDirectory = dirname(process.execPath);
  const path = [fixture.bin, bunDirectory, "/usr/bin", "/bin"].join(delimiter);
  try {
    return Bun.spawnSync([executable, ...args], {
      env: {
        CALLS_FILE: fixture.callsFile,
        COUNT_FILE: countFile,
        FILTER_FILE: fixture.filterFile,
        MODE: fixture.mode,
        PATH: path,
      },
    });
  } catch (error: unknown) {
    throw new Error("failed to run command entrypoint", { cause: error });
  }
};

describe("remove-claude-commits entrypoint", () => {
  test("reports a non-repository error and exits unsuccessfully", () => {
    const fixture = setup("outside");
    const result = runCommand(fixture);
    const stderr = result.stderr.toString();

    expect(result.exitCode).toBe(1);
    expect(stderr).toContain("not a git repository");
  });

  test("refuses a dirty working tree", () => {
    const fixture = setup("dirty");
    const result = runCommand(fixture);
    const stderr = result.stderr.toString();

    expect(result.exitCode).toBe(1);
    expect(stderr).toContain("working tree is dirty");
  });

  test("reports no work and exits successfully", () => {
    const fixture = setup("clean");
    const result = runCommand(fixture);
    const stdout = result.stdout.toString();

    const filterCalled = existsSync(fixture.filterFile);
    expect(result.exitCode).toBe(0);
    expect(stdout).toContain("Nothing to clean");
    expect(filterCalled).toBe(false);
  });

  test("dry-run reports matching commits without calling the rewrite tool", () => {
    const fixture = setup("matches");
    const result = runCommand(fixture, ["--dry-run"]);
    const stdout = result.stdout.toString();
    const callsBuffer = readFixture(fixture.callsFile);
    const calls = callsBuffer.toString("utf8");

    const filterCalled = existsSync(fixture.filterFile);
    expect(result.exitCode).toBe(0);
    expect(stdout).toContain("--dry-run: no changes made");
    expect(calls).toContain("log --all --format=%h %s --grep=Co-Authored-By");
    expect(filterCalled).toBe(false);
  });

  test("uses the fake rewrite tool and propagates its completion", () => {
    const fixture = setup("matches");
    const result = runCommand(fixture);
    const stdout = result.stdout.toString();
    const filterArgsBuffer = readFixture(fixture.filterFile);
    const filterArgsText = filterArgsBuffer.toString();
    const filterArgsParts = filterArgsText.split("\0");
    const filterArgs = filterArgsParts.filter(Boolean);

    expect(result.exitCode).toBe(0);
    expect(filterArgs).toEqual([
      "--message-callback",
      "return re.sub(rb'\\n*Co-Authored-By[^\\n]*\\n*', b'\\n', message).strip() + b'\\n'",
      "--force",
    ]);
    expect(stdout).toContain("Removed 1 Co-Authored-By lines");
  });
});
