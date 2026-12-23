{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.178.0";
  targets = {
    aarch64-darwin = {
      name = "aarch64-apple-darwin";
      sha256 = "a28d9ea62b56fd3a14769f045f433020f654ebc72255cb998d82b59ae0bcbbf7";
      host = {
        name = "code-mode-host-aarch64-apple-darwin";
        sha256 = "93b19063910f2e76f6171ff351e030eb80dfc34d7b46c54196e514c15ac23673";
      };
    };
    aarch64-linux = {
      name = "aarch64-unknown-linux-musl";
      sha256 = "bb12c2b70cfbdddf9a3026799980a02657e91bf295a94a1490b54f760b869dea";
      host = {
        name = "code-mode-host-aarch64-unknown-linux-musl";
        sha256 = "44d094d45a2d73605ff7fce26c67b6b38499194a7585e3eebadc2f2fd26e1518";
      };
    };
    x86_64-linux = {
      name = "x86_64-unknown-linux-musl";
      sha256 = "0509630fd2a65c6dd96b3bb6fdd7e3922c78899b324be86748f6fc3535b8705f";
      host = {
        name = "code-mode-host-x86_64-unknown-linux-musl";
        sha256 = "66685c35e777bb019458795df0a1ac4865dd3e3e7c489fc703d45c2198108112";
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
