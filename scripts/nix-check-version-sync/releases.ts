import type {
  FlakeInput,
  InputName,
  ReleaseErrorCode,
  ReleaseFailure,
  Result,
} from "./types.ts";

const releasePatterns: Readonly<Record<InputName, RegExp>> = {
  "home-manager": /home-manager\.url\s*=\s*"[^"\n]*release-(\d+\.\d+)"/,
  "nix-darwin": /nix-darwin\.url\s*=\s*"[^"\n]*nix-darwin-(\d+\.\d+)"/,
  nixpkgs: /nixpkgs\.url\s*=\s*"[^"\n]*nixos-(\d+\.\d+)"/,
};

const failureMessages: Readonly<Record<ReleaseErrorCode, string>> = {
  "release-mismatch": "release mismatch",
  "release-not-found": "release not found",
};

const parseRelease = (input: FlakeInput): Result<string, ReleaseFailure> => {
  const pattern = releasePatterns[input.name];
  const match = pattern.exec(input.source);
  const release = match?.[1];
  if (release === undefined) {
    return {
      error: { code: "release-not-found", file: input.file, input: input.name },
      success: false,
    };
  }
  return { data: release, success: true };
};

const checkInput = (
  input: FlakeInput,
  expected: string,
): readonly ReleaseFailure[] => {
  const parsed = parseRelease(input);
  if (!parsed.success) return [parsed.error];
  if (parsed.data === expected) return [];
  return [
    {
      actual: parsed.data,
      code: "release-mismatch",
      expected,
      file: input.file,
      input: input.name,
    },
  ];
};

export const checkReleaseSync = (
  root: FlakeInput,
  inputs: readonly FlakeInput[],
): Result<string, readonly ReleaseFailure[]> => {
  const reference = parseRelease(root);
  if (!reference.success) return { error: [reference.error], success: false };
  const failures = inputs.flatMap((input) => checkInput(input, reference.data));
  if (failures.length > 0) return { error: failures, success: false };
  return { data: reference.data, success: true };
};

export const formatReleaseFailure = (failure: ReleaseFailure): string => {
  const message = failureMessages[failure.code];
  const location = `${failure.file} (${failure.input})`;
  if (failure.code === "release-not-found") return `${message}: ${location}`;
  return `${message}: ${location} ${failure.actual} (root: ${failure.expected})`;
};
