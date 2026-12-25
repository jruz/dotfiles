import { z } from "zod";
import configurations from "../flake-updates.json";

const CommonSchema = z.object({
  name: z.string().min(1),
  path: z.string().min(1),
});

const RegistrySchema = CommonSchema.extend({
  distTag: z.string().min(1),
  packageName: z.string().min(1),
});

const ManifestSchema = CommonSchema.extend({
  kind: z.literal("manifest"),
  manifestUrl: z.url(),
}).readonly();

const NativeSchema = RegistrySchema.extend({
  kind: z.literal("native"),
  unstableDistTag: z.string().min(1),
}).readonly();

const NpmSchema = RegistrySchema.extend({
  kind: z.literal("npm"),
  repository: z.string().regex(/^[\w.-]+\/[\w.-]+$/),
  tagPrefix: z.string(),
}).readonly();

const ConfigurationSchema = z.discriminatedUnion("kind", [
  NpmSchema,
  NativeSchema,
  ManifestSchema,
]);
const ConfigurationKeySchema = z.string();
const ConfigurationsSchema = z
  .record(ConfigurationKeySchema, ConfigurationSchema)
  .readonly();

export type NpmConfig = z.infer<typeof NpmSchema>;

export const readConfiguration = (name: unknown) => {
  const key = z.string().min(1).parse(name);
  const configs = ConfigurationsSchema.parse(configurations);
  return ConfigurationSchema.parse(configs[key]);
};
