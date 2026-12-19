{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.177.3";
  targets = {
    aarch64-darwin = {
      name = "aarch64-apple-darwin";
      sha256 = "f6b0aa9a547a3e51c160103e7bc75d5070842e8986d9b134b52d25ee4b70ba34";
      host = {
        name = "code-mode-host-aarch64-apple-darwin";
        sha256 = "088606fb46287cc3e1ee976e4ec15f31c6c9b6e260d7823cc72bd00a5f744cd6";
      };
    };
    aarch64-linux = {
      name = "aarch64-unknown-linux-musl";
      sha256 = "88db59695c8cf9637ae9ac9978e037d969d11c1d862f7e26847af44803746080";
      host = {
        name = "code-mode-host-aarch64-unknown-linux-musl";
        sha256 = "2e90adae0a2d48c4527bb0d66a6cd7cf7d9597ec6c84141777370033cd014dbe";
      };
    };
    x86_64-linux = {
      name = "x86_64-unknown-linux-musl";
      sha256 = "bd983f2a0525cef736287e86eccc741b51867252eea891ecc2967ad6c83e191a";
      host = {
        name = "code-mode-host-x86_64-unknown-linux-musl";
        sha256 = "f3a06d6cbb093796a7bb05e4fd5bf49830f4f4f7c1ad1370bf3d6a19132512ce";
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
