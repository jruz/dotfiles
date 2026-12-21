import { expect, test } from "bun:test";
import {
  copyFile,
  mkdir,
  mkdtemp,
  readFile,
  rm,
  symlink,
  writeFile,
} from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";

const source = `{
  version = "1.0.0";
  targets = {
    aarch64-darwin = {
      name = "darwin-arm64";
      sha256 = "old-darwin";
    };
    aarch64-linux = {
      name = "linux-arm64";
      sha256 = "old-arm";
    };
    x86_64-linux = {
      name = "linux-x64";
      sha256 = "old-linux";
    };
  };
}`;

const scripts = [
  "native-package-update.ts",
  "renovate-package-hashes.ts",
  "flake-updates.json",
  "lib/flake-update-config.ts",
  "lib/log.ts",
  "lib/npm-release.ts",
  "lib/output.ts",
  "lib/table.ts",
  "lib/table.types.ts",
];

const preload = `
const scenario = process.env.SCENARIO;
globalThis.fetch = async (url) => {
  const address = String(url);
  await Bun.write(process.env.REQUESTS, (await Bun.file(process.env.REQUESTS).text()) + address + "\\n");
  if (address === "https://registry.npmjs.org/%40anthropic-ai%2Fclaude-code") {
    if (scenario === "registry-failure") return new Response("failed", {status: 503});
    const stable = scenario === "current" ? "1.0.0" : "2.0.0";
    return Response.json({"dist-tags": {stable, latest: "3.0.0"}});
  }
  const manifests = [
    "https://downloads.claude.ai/claude-code-releases/2.0.0/manifest.json",
    "https://downloads.claude.ai/claude-code-releases/3.0.0/manifest.json",
  ];
  if (manifests.includes(address)) {
    if (scenario === "manifest-failure") return new Response("failed", {status: 503});
    const platforms = scenario === "missing-target" ? {} : {
      "darwin-arm64": {checksum: "new-darwin"},
      "linux-arm64": {checksum: "new-arm"},
      "linux-x64": {checksum: "new-linux"},
    };
    return Response.json({platforms});
  }
  throw new Error("unexpected request: " + address);
};
`;

const prepare = async (root: string) => {
  const copies = scripts.map(async (script) => {
    const target = join(root, "scripts", script);
    const directory = dirname(target);
    const original = join(import.meta.dir, script);
    await mkdir(directory, { recursive: true });
    await copyFile(original, target);
  });
  await Promise.all(copies);
  const path = join(root, "home/.config/home-manager/packages/claude.nix");
  const directory = dirname(path);
  const preloadPath = join(root, "preload.ts");
  const requestsPath = join(root, "requests");
  const modules = resolve(import.meta.dir, "../node_modules");
  const fixtureModules = join(root, "node_modules");
  await mkdir(directory, { recursive: true });
  await symlink(modules, fixtureModules);
  await writeFile(path, source);
  await writeFile(preloadPath, preload);
  await writeFile(requestsPath, "");
  return path;
};

test.each([
  {
    arguments: [],
    exitCode: 0,
    name: "success",
    requests: 2,
    version: "2.0.0",
  },
  {
    arguments: ["--unstable"],
    exitCode: 0,
    name: "unstable",
    requests: 2,
    version: "3.0.0",
  },
  { arguments: [], exitCode: 2, name: "current", requests: 1, version: "" },
  {
    arguments: [],
    exitCode: 1,
    name: "registry-failure",
    requests: 1,
    version: "",
  },
  {
    arguments: [],
    exitCode: 1,
    name: "manifest-failure",
    requests: 2,
    version: "",
  },
  {
    arguments: [],
    exitCode: 1,
    name: "missing-target",
    requests: 2,
    version: "",
  },
])("native package CLI: $name", async (scenario) => {
  const temporary = tmpdir();
  const prefix = join(temporary, "native-update-test-");
  const root = await mkdtemp(prefix);
  try {
    const path = await prepare(root);
    const child = Bun.spawn(
      [
        process.execPath,
        "--preload",
        join(root, "preload.ts"),
        join(root, "scripts/native-package-update.ts"),
        "claude",
        ...scenario.arguments,
      ],
      {
        cwd: root,
        env: {
          ...process.env,
          REQUESTS: join(root, "requests"),
          SCENARIO: scenario.name,
        },
        stderr: "pipe",
        stdout: "pipe",
      },
    );
    const [exitCode, stdout, stderr] = await Promise.all([
      child.exited,
      new Response(child.stdout).text(),
      new Response(child.stderr).text(),
    ]);
    expect(exitCode, stderr).toBe(scenario.exitCode);
    const updated = await readFile(path, "utf-8");
    if (scenario.exitCode === 0) {
      const output: unknown = JSON.parse(stdout);
      const expected = source
        .replace("1.0.0", scenario.version)
        .replaceAll("old-", "new-");
      expect(output).toEqual({ version: scenario.version });
      expect(updated).toBe(expected);
    } else {
      expect(updated).toBe(source);
      expect(stdout).toBe("");
    }
    const requestsPath = join(root, "requests");
    const requests = await readFile(requestsPath, "utf-8");
    const addresses = requests.trim().split("\n");
    expect(addresses).toHaveLength(scenario.requests);
  } finally {
    await rm(root, { force: true, recursive: true });
  }
});
