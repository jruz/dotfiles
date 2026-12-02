#!/usr/bin/env -S bun --no-env-file

import { homedir } from "node:os";
import { join } from "node:path";

const [command, ...args] = process.argv.slice(2);
if (!command || command === "--help") {
  await Bun.write(Bun.stderr, "Usage: ,secrets <command> [args...]\n");
  process.exit(command === "--help" ? 0 : 2);
}

const quote = (arg: string) => `'${arg.replaceAll("'", "'\\''")}'`;
const invocation = [command, ...args].map(quote).join(" ");
const home = homedir();
const secrets = join(home, ".config", "secrets", "secrets.sops.yaml");
const result = Bun.spawnSync(
  ["sops", "exec-env", "--same-process", secrets, `exec ${invocation}`],
  { stderr: "inherit", stdin: "inherit", stdout: "inherit" },
);
process.exit(result.exitCode);
