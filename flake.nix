{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-26.11";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      nixpkgs,
      flake-utils,
      ...
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        inherit (builtins.fromJSON (builtins.readFile ./package.json)) engines;
        sandbox = pkgs.writeShellScriptBin "sandbox" ''
          export PATH=${
            pkgs.lib.makeBinPath [
              pkgs.docker-client
              pkgs.git
              pkgs.coreutils
            ]
          }:"$PATH"
          exec ${pkgs.nushell}/bin/nu ${./scripts/sandbox.nu} "$@"
        '';
        clot = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "clot";
          version = "0.3.0";
          src =
            let
              platform =
                {
                  aarch64-darwin = "macos-aarch64";
                  x86_64-darwin = "macos-x86_64";
                  aarch64-linux = "linux-aarch64";
                  x86_64-linux = "linux-x86_64";
                }
                .${system};
            in
            pkgs.fetchurl {
              url = "https://github.com/jruz/clot/releases/download/v${finalAttrs.version}/clot-${platform}";
              sha256 =
                {
                  macos-aarch64 = "91ec9bde09269d10a7ce723f6e463c96c39b887856353f4634135fe10ef57539";
                  macos-x86_64 = "672fcb187ad81f15f181b8d40655e548403fa1e38df561c6ab8647c1e908a350";
                  linux-aarch64 = "20c36f13bdc0a69565edfb04293135a6a266cd5df5d668657e258c45a517b83f";
                  linux-x86_64 = "b0c6ec721b443070bea57dfa8460a4729b042c96050bcab77465802a5c0981ba";
                }
                .${platform};
            };
          dontUnpack = true;
          dontFixup = true;
          installPhase = ''
            install -Dm755 "$src" "$out/bin/clot"
          '';
        });
        defaultPackages = with pkgs; [
          clot
          deadnix
          fd
          just
          nixfmt
          nu-lint
          nushell
          openssh
          ripgrep
          sandbox
          selene
          shellcheck
          statix
          steel
          xkcdpass
          yamllint
          zoxide
        ];
      in
      {
        meta.license = pkgs.lib.licenses.eupl12;
        devShells.default = pkgs.mkShell {
          packages = defaultPackages;

          shellHook = ''
            echo ""
            echo "  Development Shell"
            echo "  ──────────────────────"
            echo "  nixpkgs      ${pkgs.lib.trivial.release}"
            echo "  clot         ${clot.version}"
            echo "  node         ${engines.node} (docker)"
            echo "  pnpm         ${engines.pnpm} (docker)"
            echo "  bun          ${engines.bun} (docker)"
            echo ""
          '';
        };
      }
    );
}
