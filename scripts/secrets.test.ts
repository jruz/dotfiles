import { afterEach, describe, expect, test } from "bun:test";
import {
  chmodSync,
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
    rmSync(fixture, { force: true, recursive: true });
  } catch (error: unknown) {
    throw new Error("failed to remove test fixture", { cause: error });
  }
};

afterEach(() => {
  fixtures.forEach(removeFixture);
  fixtures.length = 0;
});

const setup = () => {
  try {
    const temporaryDirectory = tmpdir();
    const prefix = join(temporaryDirectory, "secrets-test-");
    const root = mkdtempSync(prefix);
    fixtures.push(root);
    const bin = join(root, "bin");
    const home = join(root, "home");
    mkdirSync(bin);
    mkdirSync(home);
    const argsFile = join(root, "args");
    const sops = join(bin, "sops");
    const script =
      "#!/bin/sh\nprintf '%s\\0' \"$@\" > \"$ARGS_FILE\"\nprintf 'fake stdout'\nprintf 'fake stderr' >&2\nexit 17\n";
    writeFileSync(sops, script);
    chmodSync(sops, 0o755);
    return { argsFile, bin, home, root };
  } catch (error: unknown) {
    throw new Error("failed to create test fixture", { cause: error });
  }
};

const runSecrets = (
  fixture: ReturnType<typeof setup>,
  args: readonly string[],
) => {
  const executable = join(import.meta.dir, "../home/.local/bin/,secrets");
  const bunDirectory = dirname(process.execPath);
  const path = [fixture.bin, bunDirectory, "/usr/bin", "/bin"].join(delimiter);
  try {
    return Bun.spawnSync([executable, ...args], {
      env: { ARGS_FILE: fixture.argsFile, HOME: fixture.home, PATH: path },
    });
  } catch (error: unknown) {
    throw new Error("failed to run secrets entrypoint", { cause: error });
  }
};

describe(",secrets entrypoint", () => {
  test("passes arguments without shell injection and preserves child output and status", () => {
    const fixture = setup();
    const result = runSecrets(fixture, ["show", "two words", "a'b"]);

    const stdout = result.stdout.toString();
    const stderr = result.stderr.toString();
    expect(result.exitCode).toBe(17);
    expect(stdout).toBe("fake stdout");
    expect(stderr).toBe("fake stderr");
    const argsBuffer = readFixture(fixture.argsFile);
    const argsContents = argsBuffer.toString();
    const argParts = argsContents.split("\0");
    const capturedArgs = argParts.filter(Boolean);
    const secretsPath = join(
      fixture.home,
      ".config",
      "secrets",
      "secrets.sops.yaml",
    );
    expect(capturedArgs).toEqual([
      "exec-env",
      "--same-process",
      secretsPath,
      "exec 'show' 'two words' 'a'\\''b'",
    ]);
  });

  test("help exits successfully without invoking sops", () => {
    const fixture = setup();
    const result = runSecrets(fixture, ["--help"]);

    expect(result.exitCode).toBe(0);
    const stderr = result.stderr.toString();
    expect(stderr).toBe("Usage: ,secrets <command> [args...]\n");
  });

  test("missing command exits with usage error", () => {
    const fixture = setup();
    const result = runSecrets(fixture, []);

    expect(result.exitCode).toBe(2);
    const stderr = result.stderr.toString();
    expect(stderr).toBe("Usage: ,secrets <command> [args...]\n");
  });
});
