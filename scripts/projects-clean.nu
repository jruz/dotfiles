use std/log

def main [
    language: string # node or rust.
    --dry-run # List folders without deleting them.
]: nothing -> nothing {
    let folder = match $language {
        node => 'node_modules'
        rust => 'target'
        _ => {
            log error 'Choose node or rust.'
            exit 1
        }
    }
    let output = (^fd --hidden --no-ignore --absolute-path --type directory --prune --exclude .git $"^($folder)$" ($env.HOME | path join dev projects))
    let paths = ($output
        | lines
        | where $language == 'node' or ($it | path dirname | path join Cargo.toml | path exists)
        | sort)
    for path in $paths { print $path }
    if $dry_run { return }
    for path in $paths { rm --recursive --force $path }
}
