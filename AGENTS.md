# Dotfiles

## Terminal Environment

- Shell: Nushell
- Terminal: Ghostty
- Multiplexer: Tmux

## Custom Binaries

- Keep custom implementations and their tests together in `scripts/`.
- Use relative symlinks in `home/.local/bin/` for Stow entrypoints.
- Prefix new custom executable names in `home/.local/bin/` with `,` (for example `,kill-port`).

## Layout and Stow

- Use `bat --style=numbers --line-range <start>:<end> <file>` to inspect a bounded file slice with line numbers.
- Do not use `sed --lines`.
- `sed` has no `--lines` flag.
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

GNU Stow symlinks these folders into `~`, and edits to stowed files take effect immediately.
Edit files in this repository rather than through symlinks in `~/.config/` or `~/.claude/`.

- `just stow-home` stows the shared `home/` directory.
- `just stow-linux` stows `home/` before `home-linux/`.
- `just stow-mac` stows `home/` before `home-mac/`.
- `just stow` picks the recipe for the current OS.
- Stow excludes `home/.config/home-manager/`.
- `mac/nix-darwin/` and `windows/` are not stowed.
- `scripts/` holds Bun and Nushell scripts for recipes and custom commands.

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

## Checks

- `just check` runs every linter in parallel.
- Run the full check after every change.
- `just fix` auto-fixes formatting and lint across all languages
- `just test` runs bun, oxlint rule and nushell tests
- Submodule recipes use `::`, never `-`
- Scoped recipes:
  - `just ts::check`
  - `just ts::fix`
  - `just nushell::check`
  - `just nushell::test`
  - `just bun::test`
  - `just nix::check`
  - `just nix::build`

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
  - For Git flakes, pin the input with `?ref=vX.Y.Z`.
  - Add the repository to the flake regex manager so Renovate refreshes `flake.lock`.
  - Package release binaries in `home/.config/home-manager/packages/` with a `version` and per-platform hashes.
  - Add a regex manager for each binary package version.
  - Register each hash source in `scripts/renovate-package-hashes.ts` so Renovate refreshes the hashes.
  - npm release channel: use the npm datasource with `followTag` pointing at the stable dist-tag.
- Post-upgrade commands must match `allowedCommands` in `~/dev/projects/server/server/renovate/config.json`.
- `just pi-update` updates Pi manually.
- `just tools::check` validates the configuration.
- `just tools::renovate-dry-run` previews lookups in `tmp/renovate-dry-run.log`.

### IB Gateway (macOS)

- `just ibgateway-check` compares the installed IB Gateway build with IBKR's latest release.
- `just ibgateway-update` downloads and verifies the latest installer, installs it under `~/Applications`, and updates the Dock launcher.
- Quit IB Gateway before updating.
- The update recipe requires Apple Silicon macOS and manages the installer disk image automatically.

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

## Configuration Files

Key configuration locations:

- Neovim: `home/.config/nvim/`
- Tmux: `home/.tmux.conf`
- Nushell: `home/.config/nushell/`

## Development Workflow

When modifying configurations:

1. Edit files in the appropriate `home*/` directory within this repository
2. `just stow` symlinks changes for the current OS.
3. `just home-manager::switch` applies changes to `home/.config/home-manager/home.nix`.
4. `just nix-darwin::switch` applies changes to `mac/nix-darwin/flake.nix`.

## Platform-Specific Notes

**macOS**: Uses both Homebrew (GUI apps) and Nix (CLI tools). System-level settings managed by nix-darwin.

**Linux/Ubuntu**: Primarily uses Nix for package management.

**Configuration Deployment**: Files are symlinked using GNU Stow, not copied. Changes to dotfiles in the repository immediately affect the live configuration.

## Working Directory

Screenshots are stored in `./tmp/`.

## Testing CLI Tool Configurations

- Keep tmux test sessions alive until the sidebar setup hook runs.
- For tests unrelated to tmux configuration, use an isolated server with `tmux -L <name> -f /dev/null`.
- Stop the isolated server after verification.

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
