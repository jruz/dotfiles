#!/usr/bin/env bun

import { $ } from "bun";
import { log } from "./lib/log.ts";
import { output } from "./lib/output.ts";

const report = {
  error: log.error,
  info: (msg: string) => {
    output.text(`[\x1b[34mINFO\x1b[0m] ${msg}`);
  },
  ok: (msg: string) => {
    output.text(`[\x1b[32mOK\x1b[0m] ${msg}`);
  },
};

const args = process.argv.slice(2);
const dryRun = args.includes("--dry-run") || args.includes("-n");

const isGit = await $`git rev-parse --is-inside-work-tree`.quiet().nothrow();
if (isGit.exitCode !== 0) {
  report.error("not a git repository");
  process.exit(1);
}

const dirty = (await $`git status --porcelain`.quiet().text()).trim();
if (dirty.length > 0) {
  report.error("working tree is dirty, commit or stash changes first");
  process.exit(1);
}

const messages = await $`git log --format=%B---SEP--- --all`.quiet().text();
const count = messages
  .split("\n")
  .filter((l) => l.includes("Co-Authored-By")).length;

report.info(`Found ${count} commit messages containing 'Co-Authored-By'`);

if (count === 0) {
  report.ok("Nothing to clean");
  process.exit(0);
}

if (dryRun) {
  report.info("Affected commits:");
  const fmt = "%h %s";
  await $`git log --all --format=${fmt} --grep=Co-Authored-By`;
  report.info("--dry-run: no changes made");
  process.exit(0);
}

report.info("Rewriting history...");

const callback = `return re.sub(rb'\\n*Co-Authored-By[^\\n]*\\n*', b'\\n', message).strip() + b'\\n'`;
await $`git-filter-repo --message-callback ${callback} --force`;

const remaining = (await $`git log --format=%B---SEP--- --all`.quiet().text())
  .split("\n")
  .filter((l) => l.includes("Co-Authored-By")).length;

report.ok(`Removed ${count - remaining} Co-Authored-By lines`);
