{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.173.0";
  targets = {
    aarch64-darwin = {
      name = "aarch64-apple-darwin";
      sha256 = "b86f5558ea21fbbbbd17bab6144484ef22988cc9cefb3e58e2d438b463ad949e";
      host = {
        name = "code-mode-host-aarch64-apple-darwin";
        sha256 = "ee9283ce93e73728f4c9563f4d606daa085620a6d684f8eb9ceb435136fa2fe0";
      };
    };
    aarch64-linux = {
      name = "aarch64-unknown-linux-musl";
      sha256 = "a85c2cbc13783d191e1828c2474e86099a6d9350dddff42aa5fd88b6d07c39cc";
      host = {
        name = "code-mode-host-aarch64-unknown-linux-musl";
        sha256 = "7cfb7a5aa5d80639a0986cb1b4efc12c73468aaf5cf8dbf381c4c1badb60305b";
      };
    };
    x86_64-linux = {
      name = "x86_64-unknown-linux-musl";
      sha256 = "9f2e6e3cc1979d74c262aab702db9c1140d3c7480594e7bc02955544ccd24619";
      host = {
        name = "code-mode-host-x86_64-unknown-linux-musl";
        sha256 = "637c7ff464ad1fc2bc5f21cafb4ceef4a638f9d247f762b754d295bb10faa61d";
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
