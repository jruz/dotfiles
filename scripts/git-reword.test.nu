use std/assert

const SCRIPT = path self git-reword.nu

def test-reword-resolves-target-and-runs-autosquash-through-isolated-git-mock []: nothing -> nothing {
    let directory = mktemp --directory
    let bin = $directory | path join bin
    mkdir $bin
    let log = $directory | path join calls
    let git = $bin | path join git
    $"#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"($log)\"\ncase \"$1\" in\n  rev-parse) printf 'abc123\\n' ;;\n  log) printf 'old subject\\n' ;;\nesac\n" | save --force $git
    ^chmod +x $git
    let nu_bin = $nu.current-exe
    let result = with-env {PATH: $"($bin):($env.PATH)"} {
        ^$nu_bin $SCRIPT HEAD 'new subject' | complete
    }
    assert equal $result.exit_code 0
    let calls = open --raw $log
    assert str contains $calls 'commit --allow-empty --only --message amend! old subject --message new subject'
    assert str contains $calls 'rebase --interactive --autosquash abc123~1'
    rm --recursive --force $directory
}
