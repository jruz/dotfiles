{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    calendula = {
      url = "github:pimalaya/calendula?ref=v1.0.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/snapshot.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pi = {
      url = "github:earendil-works/pi?ref=v1.10.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agent-sessions = {
      url = "github:jruz/agent-sessions?ref=v0.0.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agent-tool-check = {
      url = "github:jruz/agent-tool-check?ref=v0.7.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    chrome-cli = {
      url = "github:jruz/chrome-cli?ref=v0.1.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    github-settings = {
      url = "github:jruz/github-settings?ref=v0.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    woodpecker-settings = {
      url = "github:jruz/woodpecker-settings?ref=v0.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    codeberg-settings = {
      url = "git+https://codeberg.org/jruz/codeberg-settings?ref=refs/tags/v0.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-statusline = {
      url = "github:jruz/claude-statusline?ref=v0.6.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    woodpecker-channel = {
      url = "github:jruz/woodpecker-channel?ref=v0.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    template-sync = {
      url = "github:jruz/template-sync?ref=v0.4.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plan = {
      url = "github:jruz/plan?ref=v0.7.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pank = {
      url = "github:jruz/pank?ref=v0.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    slop-detector = {
      url = "github:jruz/slop-detector?ref=v0.2.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ager = {
      url = "github:jruz/ager?ref=v0.1.4";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-add-lines = {
      url = "github:jruz/git-add-lines?ref=v0.4.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-sync = {
      url = "github:jruz/git-sync?ref=v0.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      calendula,
      rex,
      pi,
      agent-sessions,
      agent-tool-check,
      chrome-cli,
      github-settings,
      woodpecker-settings,
      codeberg-settings,
      claude-statusline,
      woodpecker-channel,
      template-sync,
      plan,
      pank,
      slop-detector,
      ager,
      git-add-lines,
      git-sync,
      ...
    }:
    let
      mkHome =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          unstable = nixpkgs-unstable.legacyPackages.${system};
          unfree = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate =
              pkg:
              builtins.elem (nixpkgs.lib.getName pkg) [
                "claude"
                "agy"
              ];
          };
        in
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            agy = unfree.callPackage ./packages/agy.nix { };
            claude = unfree.callPackage ./packages/claude.nix { };
            codex = pkgs.callPackage ./packages/codex.nix { };
            herdr-core = pkgs.callPackage ./packages/herdr-core.nix { };
            devicehubctl = pkgs.callPackage ./packages/devicehubctl.nix { };
            inherit
              unstable
              calendula
              rex
              pi
              agent-sessions
              agent-tool-check
              chrome-cli
              github-settings
              woodpecker-settings
              codeberg-settings
              claude-statusline
              woodpecker-channel
              template-sync
              plan
              pank
              slop-detector
              ager
              git-add-lines
              git-sync
              system
              ;
          };
          modules = [ ./home.nix ];
        };
    in
    {
      homeConfigurations = {
        "jruz@x86_64-linux" = mkHome "x86_64-linux";
        "jruz@aarch64-linux" = mkHome "aarch64-linux";
        "jruz@aarch64-darwin" = mkHome "aarch64-darwin";
      };
    };
}
