import { readFile, writeFile } from "node:fs/promises";
import { resolve } from "node:path";
import { parseArgs } from "node:util";
import { z } from "zod";
import { readConfiguration } from "./lib/flake-update-config.ts";
import { log } from "./lib/log.ts";
import { fetchLatestVersion } from "./lib/npm-release.ts";
import { output } from "./lib/output.ts";
import {
  fetchAntigravityManifest,
  readVersion,
  refreshPackageHashes,
} from "./renovate-package-hashes.ts";

const main = async (): Promise<void> => {
  const { positionals, values } = parseArgs({
    allowPositionals: true,
    options: { unstable: { type: "boolean" } },
  });
  const name = z.string().min(1).parse(positionals[0]);
  const config = readConfiguration(name);
  if (config.kind === "npm") {
    throw new Error(`not a native package: ${name}`);
  }
  if (values.unstable && config.kind === "manifest") {
    throw new Error(`${config.name} has no unstable release channel`);
  }
  const path = resolve(import.meta.dir, "..", config.path);
  const content = await readFile(path, "utf-8");
  const current = readVersion(content, path);
  const latest =
    config.kind === "manifest"
      ? (await fetchAntigravityManifest(config.manifestUrl)).version
      : await fetchLatestVersion({
          distTag: values.unstable ? config.unstableDistTag : config.distTag,
          packageName: config.packageName,
        });
  log.info(`${config.name}: ${current} -> ${latest}`);
  if (current === latest) {
    log.ok(`${config.name} is up to date`);
    process.exit(2);
  }
  const versioned = content.replace(
    `version = "${current}";`,
    `version = "${latest}";`,
  );
  const updated = await refreshPackageHashes(name, latest, versioned);
  await writeFile(path, updated);
  log.ok(`${config.path} updated`);
  output.json({ version: latest });
};

if (import.meta.main) {
  try {
    await main();
  } catch (error: unknown) {
    log.error(`native package update: ${String(error)}`);
    process.exit(1);
  }
}
