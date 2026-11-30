const BIN = path self | path dirname | path dirname | path join home .local bin
const MOCK = path self cli-lint-regression.mock.nu
const SELECTION_MOCK = path self cli-lint-selection.mock.nu

export def fixture [commands: list<string>]: nothing -> path {
    let root = mktemp --directory
    mkdir ($root | path join bin)
    for command in $commands {
        let target = ($root | path join bin $command)
        let mock = if $command in [gum fzf] { $SELECTION_MOCK } else { $MOCK }
        cp $mock $target
        ^chmod +x $target
    }
    $root
}

export def invoke [root: path, request: record<command: string, arguments: list<string>, mode: string>]: nothing -> record {
    with-env {
        PATH: ($env.PATH | prepend ($root | path join bin))
        CLI_TEST_ROOT: $root
        CLI_TEST_MODE: $request.mode
    } {
        let command = ($BIN | path join $request.command)
        ^$command ...$request.arguments | complete
    }
}
