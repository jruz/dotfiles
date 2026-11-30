use std/assert

const SCRIPT = path self | path dirname | path join kill-port.nu
const NU = $nu.current-exe

def test-kills-only-listeners-reported-by-lsof []: nothing -> nothing {
    let root = (mktemp --directory | path expand)
    let bin = ($root | path join bin)
    mkdir $bin
    ['#!/bin/sh' 'printf "1234\\n5678\\n"'] | str join (char newline) | save ($bin | path join lsof)
    ['#!/bin/sh' 'printf "%s\\n" "$*" >> "$MOCK_CALLS"'] | str join (char newline) | save ($bin | path join kill)
    ^chmod +x ($bin | path join lsof) ($bin | path join kill)
    let calls = ($root | path join calls)
    let child_path = [$bin $env.PATH] | str join (char esep)
    let result = (with-env {PATH: $child_path, MOCK_CALLS: $calls} {
        ^$NU $SCRIPT 8080 | complete
    })
    assert equal $result.exit_code 0 $result.stderr
    assert equal (open --raw $calls | lines) ['-s TERM 1234' '-s TERM 5678']
    rm --permanent --recursive $root
}

def test-help-documents-the-port-argument []: nothing -> nothing {
    let result = (^$NU $SCRIPT --help | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert str contains $result.stdout 'TCP port whose listening processes should be stopped.'
}
