use std/assert

const SCRIPT = path self git-hook-post-merge.nu

def test-dependency-warnings-exclude-cargo []: nothing -> nothing {
    let directory = mktemp --directory
    let bin = $directory | path join bin
    mkdir $bin
    '#!/bin/sh
printf "%s\n" "$CHANGED_FILE"
' | save ($bin | path join git)
    ^chmod +x ($bin | path join git)
    for changed in ['Cargo.toml' 'Cargo.lock' 'nested/Cargo.toml' 'nested/Cargo.lock'] {
        let result = (with-env {PATH: ([$bin ...$env.PATH] | str join (char esep)), CHANGED_FILE: $changed} {
            ^$nu.current-exe $SCRIPT 0 | complete
        })
        assert equal $result.exit_code 0 $result.stderr
        assert equal $result.stdout ''
    }
    let node = (with-env {
        PATH: ([$bin ...$env.PATH] | str join (char esep))
        CHANGED_FILE: 'package.json'
    } {
        ^$nu.current-exe $SCRIPT 0 | complete
    })
    assert equal $node.exit_code 0 $node.stderr
    assert str contains $node.stdout 'Node dependencies changed'
    rm --recursive --force $directory
}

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
