{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.172.0";
  targets = {
    aarch64-darwin = {
      name = "aarch64-apple-darwin";
      sha256 = "bd121f8abd6b28b3fc476da04a348e25a83e89eda19d39107f68f8e966053092";
      host = {
        name = "code-mode-host-aarch64-apple-darwin";
        sha256 = "eab24f88e6e20c881d8c11b7f70ee220fd19a94c586ec6bcead12a20e02cb6e4";
      };
    };
    aarch64-linux = {
      name = "aarch64-unknown-linux-musl";
      sha256 = "0b99526c185a4425fe96a2214fb7b6a6a7f7c1471883b7afbebe97e15e83e79e";
      host = {
        name = "code-mode-host-aarch64-unknown-linux-musl";
        sha256 = "b6637ebaa353ea3a934d40e3751289a9a39ed81cf96fe3fa3afea11e3840dc68";
      };
    };
    x86_64-linux = {
      name = "x86_64-unknown-linux-musl";
      sha256 = "a2342a8f7f68f088be30620ccfe9cb84162c93a6b56177855961cda3ed6be392";
      host = {
        name = "code-mode-host-x86_64-unknown-linux-musl";
        sha256 = "20b0a4bcf332415a5997914c943d04af6c3627af0c379fdbf65400550e352bb4";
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
