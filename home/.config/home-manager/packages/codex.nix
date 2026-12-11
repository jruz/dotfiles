{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.174.0";
  targets = {
    aarch64-darwin = {
      name = "aarch64-apple-darwin";
      sha256 = "129aec211a2fcaffc7292fca4b7d9a413daa87b1cb562b83b31ed3058bb222d0";
      host = {
        name = "code-mode-host-aarch64-apple-darwin";
        sha256 = "d4d09c74f279325169f886aff4d0e0640a2131ce23d6d473be8fc9ea5409f058";
      };
    };
    aarch64-linux = {
      name = "aarch64-unknown-linux-musl";
      sha256 = "0e9d1672dababe7ff0acdb78126d44faefaba7481805e7f1adad6f96e371275f";
      host = {
        name = "code-mode-host-aarch64-unknown-linux-musl";
        sha256 = "3aa036ef5704bd69b6a879a2cd660269fb34419423773fbbe0fe491109b25198";
      };
    };
    x86_64-linux = {
      name = "x86_64-unknown-linux-musl";
      sha256 = "f724403204e9c42ce4d4f7d4a3de15b1d7aadb267cd0dd86e1f8d6e6da54aca1";
      host = {
        name = "code-mode-host-x86_64-unknown-linux-musl";
        sha256 = "9cdd310f36f72e7cab61856a9e21820512235bd41923eab1f86cf73623d11e74";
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
