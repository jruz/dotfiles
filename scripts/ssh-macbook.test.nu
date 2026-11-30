use std/assert

const SCRIPT = path self | path dirname | path join ssh-macbook.nu
const NU = $nu.current-exe

def test-askpass-returns-synthetic-key-through-public-entry []: nothing -> nothing {
    let root = (mktemp --directory | path expand)
    let bin = ($root | path join bin)
    mkdir $bin
    [
        '#!/bin/sh'
        'printf "%s\\n" "$*" > "$MOCK_CALLS"'
        '"$SSH_ASKPASS" > "$MOCK_KEY"'
    ] | str join (char newline) | save ($bin | path join ',secrets')
    ^chmod +x ($bin | path join ',secrets')
    let calls = ($root | path join calls)
    let key = ($root | path join key)
    let child_path = [$bin ($NU | path dirname) $env.PATH] | str join (char esep)
    let entry = ($env.PWD | path join home .local bin ',ssh-macbook')
    hide-env --ignore-errors SSH_ASKPASS MACBOOK_KEY
    let result = (with-env {
        PATH: $child_path
        MOCK_CALLS: $calls
        MOCK_KEY: $key
        MACBOOK_KEY: 'synthetic-key'
    } {
        ^$NU $entry host.example -- -p 2222 | complete
    })
    assert equal $result.exit_code 0 $result.stderr
    assert equal (open --raw $calls | str trim) 'ssh macbook host.example -- -p 2222'
    assert equal (open --raw $key | str trim) 'synthetic-key'
    rm --permanent --recursive $root
}
