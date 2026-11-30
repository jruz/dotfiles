use std/assert

const SCRIPT = path self git-hook-post-rewrite.nu

def test-post-rewrite-ignores-non-rebase-operations []: nothing -> nothing {
    let directory = mktemp --directory
    let bin = $directory | path join bin
    mkdir $bin
    let log = $directory | path join calls
    let git = $bin | path join git
    $"#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"($log)\"\n" | save --force $git
    ^chmod +x $git
    let nu_bin = $nu.current-exe
    let result = with-env {PATH: $"($bin):($env.PATH)"} {
        ^$nu_bin $SCRIPT amend | complete
    }
    assert equal $result.exit_code 0
    assert not ($log | path exists)
    rm --recursive --force $directory
}

def test-post-rewrite-runs-post-merge-only-for-rebase []: nothing -> nothing {
    let directory = mktemp --directory
    let bin = $directory | path join bin
    mkdir $bin
    let log = $directory | path join calls
    let git = $bin | path join git
    $"#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"($log)\"\n" | save --force $git
    ^chmod +x $git
    let nu_bin = $nu.current-exe
    let result = with-env {PATH: $"($bin):($env.PATH)"} {
        ^$nu_bin $SCRIPT rebase | complete
    }
    assert equal $result.exit_code 0
    assert equal (open --raw $log | str trim) 'hook run --ignore-missing post-merge -- 0'
    rm --recursive --force $directory
}
