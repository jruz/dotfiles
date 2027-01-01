{
  config,
  pkgs,
  unstable,
  agy,
  claude,
  codex,
  chrome-cli,
  herdr-core,
  devicehubctl,
  calendula,
  rex,
  pi,
  agent-sessions,
  agent-tool-check,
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
  system,
  ...
}:

let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  homeDirectory = if isDarwin then "/Users/jruz" else "/home/jruz";

in
{
  home = {
    username = "jruz";
    inherit homeDirectory;
    stateVersion = "25.05";

    packages =
      with pkgs;
      [
        watch
        calendula.packages.${system}.default
        curl
        fd
        fontconfig
        fzf
        gum
        age
        sops
        aria2
        util-linux
        coreutils
        ffmpeg
        gawk
        gnupg
        gnused
        tree
        jq
        yq-go
        lsd
        procs
        hyperfine
        zenith
        ripgrep
        bat
        sd
        bottom
        rlwrap
        stow
        unzip
        wget
        xclip
        xkcdpass
        zip
        yazi
        signal-cli
        mermaid-cli
        ntfy-sh
        vhs
        lsof
        sshpass

        # LANGUAGES ------------------
        babashka
        steel
        bun

        # GIT ------------------------
        delta
        gh
        git
        git-filter-repo
        gitui
        jujutsu
        lazygit

        # SHELLS ---------------------
        atuin
        zellij
        nushell
        zsh
        zinit
        unstable.tmux
        unstable.tmuxinator
        starship
        zoxide

        # EDITORS --------------------
        helix
        # emacs-nox

        # BUILD ----------------------
        openssl

        # VIM ------------------------
        vim
        tree-sitter
        shellcheck
        stylua
        schemat
        selene
        luajitPackages.jsregexp
        lua-language-server
        bash-language-server
        typescript-language-server
        vscode-langservers-extracted # eslint, jsonls, html, css
        terraform-ls
        tflint
        tfsec
        pylyzer
        shfmt

        # Nix -----------------------
        nixd
        nixfmt

        # AI -------------------------
        agy
        claude
        codex
        herdr-core
        pi.packages.${system}.default
        agent-sessions.packages.${system}.default
        agent-tool-check.packages.${system}.default

        # PERSONAL PROJECTS -------
        chrome-cli.packages.${system}.default
        github-settings.packages.${system}.default
        woodpecker-settings.packages.${system}.default
        codeberg-settings.packages.${system}.default
        claude-statusline.packages.${system}.default
        woodpecker-channel.packages.${system}.default
        template-sync.packages.${system}.default
        plan.packages.${system}.default
        pank.packages.${system}.default
        slop-detector.packages.${system}.default
        ager.packages.${system}.default
        git-add-lines.packages.${system}.default
        git-sync.packages.${system}.default

        # CLOJURE --------------------
        clojure-lsp
        clj-kondo
        joker
      ]
      ++ (with unstable; [
        just
        just-lsp
        neovim
        oxfmt
        oxlint
        nerd-fonts.dejavu-sans-mono
        nerd-fonts.lekton
        usage
        woodpecker-cli
      ])
      ++ [ rex.packages.${system}.default ]
      ++ (pkgs.lib.optionals isDarwin [
        darwin.trash
        devicehubctl
      ])
      ++ (pkgs.lib.optionals (!isDarwin) [
        bubblewrap
        chromium
        ghostty.terminfo
        openssh
        trash-cli
      ])
      ++ (pkgs.lib.optionals (system == "x86_64-linux") [
        masterpdfeditor4
      ]);

    file = {
      "dev/projects/agent-config/skills/agent-sessions".source =
        "${agent-sessions}/skills/agent-sessions";
      "dev/projects/agent-config/skills/plan-md".source = "${plan}/skills/plan-md";
      "dev/projects/agent-config/skills/template".source = "${template-sync}/skills/template";
    }
    // pkgs.lib.optionalAttrs isDarwin {
      "Library/Application Support/calendula".source =
        config.lib.file.mkOutOfStoreSymlink "${homeDirectory}/.config/calendula";
      "Library/Application Support/nushell".source =
        config.lib.file.mkOutOfStoreSymlink "${homeDirectory}/.config/nushell";
    };
  };

  programs.direnv = {
    enable = true;
    package = unstable.direnv;
    nix-direnv.enable = true;
    enableZshIntegration = false;
    enableNushellIntegration = false;
    config.global.warn_timeout = "0s";
  };

  programs.home-manager.enable = true;

  nixpkgs.config.allowUnfree = true;
}
