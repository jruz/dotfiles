import { z } from "zod";
import configurations from "../flake-updates.json";

const CommonSchema = z.object({
  distTag: z.string().min(1),
  name: z.string().min(1),
  packageName: z.string().min(1),
  path: z.string().min(1),
});

const NativeSchema = CommonSchema.extend({
  kind: z.literal("native"),
  unstableDistTag: z.string().min(1),
}).readonly();

const NpmSchema = CommonSchema.extend({
  kind: z.literal("npm"),
  repository: z.string().regex(/^[\w.-]+\/[\w.-]+$/),
  tagPrefix: z.string(),
}).readonly();

const ConfigurationSchema = z.discriminatedUnion("kind", [
  NpmSchema,
  NativeSchema,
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
