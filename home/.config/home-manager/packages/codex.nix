{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.177.4";
  targets = {
    aarch64-darwin = {
      name = "aarch64-apple-darwin";
      sha256 = "3e43ec65bf306ff632639c68dda3be8569abae488898e5ac32fd33ddaf0338f1";
      host = {
        name = "code-mode-host-aarch64-apple-darwin";
        sha256 = "f9ee10240197b97e6a09ba7f6d02a0d4eb55aec8b56850837b20aeefbf019795";
      };
    };
    aarch64-linux = {
      name = "aarch64-unknown-linux-musl";
      sha256 = "191243322a421a9d6004051abae7258438566b726ac748d91a10c6aaf01bfeff";
      host = {
        name = "code-mode-host-aarch64-unknown-linux-musl";
        sha256 = "5137c24c435d6f1b1bc6961eb76774633e9672d4ae0ae4df915d021f2dac4dc4";
      };
    };
    x86_64-linux = {
      name = "x86_64-unknown-linux-musl";
      sha256 = "ce7f935d57c42f85e579062da33705e99bd1f88dd174d2abd866db077e63d22c";
      host = {
        name = "code-mode-host-x86_64-unknown-linux-musl";
        sha256 = "cef25d7c09536ee5cf7584e8fb0ace45c8ea589079919c6fcdc1dcca9a8190ae";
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
