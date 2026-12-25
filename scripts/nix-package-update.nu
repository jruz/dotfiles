use std/log

const CONFIGURATION = path self flake-updates.json

def run-command [command: string, arguments: list<string>]: nothing -> nothing {
    run-external $command ...$arguments out> /dev/stderr
}

def commit-update [config: record, version: string]: nothing -> nothing {
    run-command git [
        commit
        --only
        --message
        $"[deps] ($config.name): Update to ($version)"
        --
        ...$config.paths
    ]
}

# Update a flake package, switch Home Manager, and commit the result.
def main [
    package: string # Package name from flake-updates.json.
    --unstable # Follow the package's unstable release channel.
]: nothing -> nothing {
    let packages = open $CONFIGURATION
    let package_config = ($packages | get --optional $package)
    if $package_config == null {
        let allowed = ($packages | columns | sort | str join ', ')
        log error $"Unknown package: ($package). Allowed packages: ($allowed)."
        exit 1
    }
    let script = match $package_config.kind {
        "npm" => "scripts/npm-flake-update.ts"
        "native" | "manifest" => "scripts/native-package-update.ts"
        _ => {
            log error $"Unknown update kind: ($package_config.kind)"
            exit 1
        }
    }
    if $unstable and ($package_config.unstableDistTag? == null) {
        log error $"($package_config.name) has no unstable release channel"
        exit 1
    }
    let flags = if $unstable { [--unstable] } else { [] }
    let config = {
        name: $package_config.name
        paths: (match $package_config.kind {
            "npm" => [$package_config.path home/.config/home-manager/flake.lock]
            "native" | "manifest" => [$package_config.path]
        })
    }
    let status = ^git status --porcelain -- ...$config.paths
    if ($status | is-not-empty) {
        log error $"Commit or stash existing ($config.name) source/lockfile changes first"
        exit 1
    }
    let update = (^sandbox bun run $script $package ...$flags err> /dev/stderr | complete)
    if $update.exit_code == 2 { return }
    if $update.exit_code != 0 {
        log error $"($config.name) updater failed with exit code ($update.exit_code)"
        exit 1
    }
    let version = ($update.stdout | from json | get version | into string)
    run-command just ["home-manager::switch"]
    commit-update $config $version
}
