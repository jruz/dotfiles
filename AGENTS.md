# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Terminal Environment

- Shell: Nushell
- Terminal: Ghostty
- Multiplexer: Zellij

## Custom Binaries

- Prefix custom executable names in `home/.local/bin/` with `,` (for example `,kill-port`).

## Tool Usage

- Use `bat --style=numbers --line-range <start>:<end> <file>` to inspect a bounded file slice with line numbers.
- Do not use `sed --lines`; `sed` has no `--lines` flag.
- Never run broad filesystem searches over `~`, `~/Library` or `/`.

## Repository Overview

This is a dotfiles repository that manages configuration files and application installations across multiple platforms (macOS, Linux/Ubuntu, Windows/WSL2) using a multi-layered approach.

## Personal Projects

Personal projects are located at `~/dev/projects/`.

## Architecture

The repository is organized into platform-specific directories with a shared base:

- `home/` - Base configuration files shared across all platforms
- `home-mac/` - macOS-specific configurations
- `home-linux/` - Linux-specific configurations
- `ubuntu/` - Ubuntu-specific configurations
- `windows/` - Windows-specific configurations
- `mac/nix-darwin/` - Nix Darwin system configuration for macOS

Configuration deployment uses GNU Stow to symlink files from these directories to the home directory.

**IMPORTANT**: When editing configuration files, ALWAYS edit the source files in this repository (e.g., `home/.config/...`), NOT the symlinked files in `~/`. The files in `~/.config/` are symlinks pointing back to this repo. Editing directly in `~/.claude/` or `~/.config/` would work but defeats the purpose of version control. Always make changes here in the dotfiles repo.

## Package Management Strategy

The repository uses a two-tier package management approach:

1. **CLI Tools**: Managed via Nix + Home Manager (`home/.config/home-manager/home.nix`)
   - Cross-platform CLI tools
   - Development tools (git, editors, shells)
   - Fonts (Nerd Fonts)

2. **GUI Applications (macOS)**: Managed via Homebrew (`home-mac/Brewfile`)
   - Desktop applications installed via Homebrew casks
   - Mac App Store apps installed via `mas`

**IMPORTANT**: Always use `just` recipes instead of running raw commands like `brew bundle`, `home-manager switch`, or `darwin-rebuild switch`. The justfile wraps these commands with additional setup steps. Run `just --list` to see available recipes.

## Development Sandbox

- The root `flake.nix` provides `sandbox` through the default development shell.
- `sandbox` picks the image from the command: `pnpm` and `node` use the node image, `bun` uses the bun image.
- Install dependencies and run dependency tools with `sandbox pnpm`, for example `sandbox pnpm exec tsc`.
- Run scripts and tests with `sandbox bun`.
- Docker uses its active context; no OrbStack-specific context is required.
- The Git root is mounted at `/app` and the working directory follows the current subdirectory; the container root filesystem is read-only.
- The container runs as the host user, so files it writes keep your ownership.
- Dependencies live in the repository `node_modules`.
- The pnpm store `~/.local/share/pnpm` and cache `~/.cache/pnpm` are shared with the host at the same paths.
- Files inside the repository remain accessible and writable, including live dotfiles.

## TypeScript Tooling

- Run `just ts::check` for TypeScript checks.
- Run `just ts::fix` for lint fixes and formatting.
- Run `just bun::test` for script tests.

## Herdr

- Personal configuration: `home/.config/herdr-app/`.
- Git tracking exceptions: `home/.config/herdr-app/.gitignore`.
- Mod development and deployment guidance: `~/dev/projects/herdr-mods/AGENTS.md`.

## Common Commands

### Initial Setup

Stow dotfiles on macOS:

```bash
just stow-mac
```

Stow dotfiles on Linux:

```bash
just stow-linux
```

Just base home directory:

```bash
just stow-home
```

### Package Management

Install GUI applications on macOS:

```bash
just mac-install
```

Update Homebrew packages on macOS:

```bash
just mac-update
```

Preview which Homebrew packages would be uninstalled (dry run):

```bash
just mac-uninstall-dry-run
```

Uninstall Homebrew packages not in Brewfile:

```bash
just mac-uninstall
```

Update and apply Home Manager configuration:

```bash
just home-manager::update
```

Upgrade Nix channels, Nix, Home Manager, and nix-darwin on macOS:

```bash
just nix-full-upgrade
```

### Nix Darwin (macOS System Configuration)

- Never run `activateSettings`.

The nix-darwin configuration in `mac/nix-darwin/flake.nix` manages system-level macOS settings including dock preferences, finder settings, and system defaults.

Edit nix-darwin configuration:

```bash
just nix-darwin::edit
```

Apply nix-darwin changes:

```bash
just nix-darwin::switch
```

Update nix-darwin flake:

```bash
just nix-darwin::update
```

View differences between active and dotfiles version:

```bash
just nix-darwin::diff
```

The nix-darwin configuration is deployed to `~/.config/nix-darwin` and applied via `darwin-rebuild`.

### Renovate

- The self-hosted runner reads `renovate.json` and opens PRs that automerge after CI passes.
- Releases wait 7 days, except `jruz/*` repositories.
- Pin every Home Manager dependency to a stable release so Renovate can bump it:
  - Git repository with a flake: add a flake input with `?ref=vX.Y.Z` and add the repository to the flake regex manager. Renovate refreshes `flake.lock`.
  - Release binaries: package them in `home/.config/home-manager/packages/` with a `version` and per-platform hashes, add a regex manager for the version, and add the hash source to `scripts/renovate-package-hashes.ts`. Renovate refreshes the hashes.
  - npm release channel: use the npm datasource with `followTag` pointing at the stable dist-tag.
- Post-upgrade commands must match `allowedCommands` in `~/dev/projects/server/server/renovate/config.json`.
- Pi is updated manually with `just pi-update`.
- Validate with `just tools::check`.
- Preview lookups with `just tools::renovate-dry-run` and read `tmp/renovate-dry-run.log`.

### IB Gateway (macOS)

- `just ibgateway-check` compares the installed IB Gateway build with IBKR's latest release.
- `just ibgateway-update` downloads and verifies the latest installer, installs it under `~/Applications`, and updates the Dock launcher.
- Quit IB Gateway before updating. The update recipe requires Apple Silicon macOS and manages the installer disk image automatically.

### macOS Notifications (ntfy)

- Requires `ntfy` and `terminal-notifier`.
- The subscriber loads `NTFY_CHANNEL_DESKTOP` from `~/.env`.
- `just ntfy-install` installs and starts the login LaunchAgent.
- The LaunchAgent restarts the subscriber if it exits.
- `just ntfy-subscribe` starts a stopped subscriber.
- Incoming messages show their title and body as macOS notifications with sound.
- `just ntfy-stop` stops the subscriber.
- Restart by stopping then subscribing again.
- Logs: `~/Library/Logs/ntfy-subscribe.log`.

### System Updates

Ubuntu full system upgrade:

```bash
just ubuntu-update
```

## Configuration Files

Key configuration locations:

- Neovim: `home/.config/nvim/`
- Zsh: `home/.zshrc`, `home/.config/zsh/`
- Tmux: `home/.tmux.conf`
- Helix: `home/.config/helix/`
- Yazi: `home/.config/yazi/`
- Ripgrep: `home/.config/rg/config`
- Alacritty: `home/.config/alacritty/`
- Ghostty: `home/.config/ghostty/`
- Git UI tools: `home/.config/gitui/`, `home/.config/lazygit/`

## Development Workflow

When modifying configurations:

1. Edit files in the appropriate `home*/` directory within this repository
2. Run the appropriate `just stow-*` command to symlink changes
3. For Nix Home Manager changes, edit `home/.config/home-manager/home.nix` and run `just home-manager::switch`
4. For macOS system settings, edit `mac/nix-darwin/flake.nix` and use `just nix-darwin::switch`

## Platform-Specific Notes

**macOS**: Uses both Homebrew (GUI apps) and Nix (CLI tools). System-level settings managed by nix-darwin.

**Linux/Ubuntu**: Primarily uses Nix for package management.

**Configuration Deployment**: Files are symlinked using GNU Stow, not copied. Changes to dotfiles in the repository immediately affect the live configuration.

## Working Directory

Screenshots are stored in `./tmp/`.

## Testing CLI Tool Configurations

Before telling the user a CLI tool configuration is working, use VHS to take a screenshot and verify it yourself:

```bash
# Create a tape file in tmp/
cat > tmp/test.tape << 'EOF'
Output tmp/preview.png
Set Shell zsh
Set FontSize 14
Set Width 1200
Set Height 600
Set Theme "Catppuccin Mocha"

Type "zellij"  # or whatever CLI tool
Enter
Sleep 2s
Screenshot tmp/preview.png
Type "exit"
Enter
Sleep 500ms
EOF

# Run VHS to capture screenshot
vhs tmp/test.tape

# Then read the screenshot to verify
```

This prevents wasting the user's time with trial-and-error iterations.
