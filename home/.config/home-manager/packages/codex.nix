{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.179.0";
  targets = {
    aarch64-darwin = {
      name = "aarch64-apple-darwin";
      sha256 = "284f2bc9c57035c21502ccbec64ffee0f3b10f869f84c639b2cfaf636c9bfb60";
      host = {
        name = "code-mode-host-aarch64-apple-darwin";
        sha256 = "46ae079ac2362fe08aa1d9b54fc14e72c90f7986a7933665a67f1b1f963b7839";
      };
    };
    aarch64-linux = {
      name = "aarch64-unknown-linux-musl";
      sha256 = "822d7addc8c196cb61a6e34a6f5f95bbd8a60932c348784e70d6535582097a04";
      host = {
        name = "code-mode-host-aarch64-unknown-linux-musl";
        sha256 = "7dd644f82480a0b45ea7e0591b2a5153d3052d8493d952ef2dbd4d8562b20d35";
      };
    };
    x86_64-linux = {
      name = "x86_64-unknown-linux-musl";
      sha256 = "8b465d21c85547983e2b4c789f5c05075b746fcff7cd67455b65481c78c93e74";
      host = {
        name = "code-mode-host-x86_64-unknown-linux-musl";
        sha256 = "38d6eed0a9bd7c7aad9d038c9a9c3bad36edf669b9523aec4723abef11b3763a";
      };
    };
  };
  target = targets.${stdenv.hostPlatform.system};
  release = asset: {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-${asset.name}.tar.gz";
    inherit (asset) sha256;
  };
in
stdenv.mkDerivation {
  pname = "codex";
  inherit version;

  srcs = [
    (fetchurl (release target))
    (fetchurl (release target.host))
  ];

  sourceRoot = ".";
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 "codex-${target.name}" "$out/bin/codex"
    install -Dm755 "codex-${target.host.name}" "$out/bin/codex-code-mode-host"
    runHook postInstall
  '';

  meta = {
    description = "Codex - OpenAI coding agent in your terminal";
    homepage = "https://github.com/openai/codex";
    license = lib.licenses.asl20;
    platforms = builtins.attrNames targets;
    mainProgram = "codex";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
