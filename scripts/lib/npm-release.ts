import { z } from "zod";
import type { NpmConfig } from "./flake-update-config.ts";

const RegistryTagSchema = z.string();
const RegistryTagsSchema = z.record(RegistryTagSchema, RegistryTagSchema);
const NpmRegistrySchema = z
  .object({ "dist-tags": RegistryTagsSchema })
  .readonly();

type ReleaseConfig = Readonly<Pick<NpmConfig, "packageName" | "distTag">>;

export const fetchLatestVersion = async (
  config: ReleaseConfig,
): Promise<string> => {
  const response = await fetch(
    `https://registry.npmjs.org/${encodeURIComponent(config.packageName)}`,
  );
  if (!response.ok) {
    throw new Error(`npm registry returned ${response.status}`);
  }
  const body: unknown = await response.json();
  const data = NpmRegistrySchema.parse(body);
  return z.string().min(1).parse(data["dist-tags"][config.distTag]);
};
