use std/assert

const SCRIPT = path self git-hook-post-merge.nu

def test-post-merge-reads-changes-from-git []: nothing -> nothing {
    let directory = mktemp --directory
    let bin = $directory | path join bin
    mkdir $bin
    let log = $directory | path join calls
    let git = $bin | path join git
    $"#!/bin/sh\nprintf '%s\\n' \"$*\" >> \"($log)\"\nprintf ''\n" | save --force $git
    ^chmod +x $git
    let nu_bin = $nu.current-exe
    let result = with-env {PATH: $"($bin):($env.PATH)"} {
        ^$nu_bin $SCRIPT 0 | complete
    }
    assert equal $result.exit_code 0
    assert str contains (open --raw $log) 'diff-tree -r --name-only ORIG_HEAD HEAD'
    rm --recursive --force $directory
}
