use std/assert

const SCRIPT = path self | path dirname | path join ip-info.nu | path expand
const NU = $nu.current-exe

def test-reports-ip-with-stubbed-network-and-macos-dependencies []: nothing -> nothing {
    let root = (mktemp --directory | path expand)
    let bin = ($root | path join bin)
    mkdir $bin
    ['#!/bin/sh' 'printf "192.0.2.10\\n"'] | str join (char newline) | save ($bin | path join ipconfig)
    ['#!/bin/sh' 'printf "nameserver[0] : 100.64.0.1\\n"'] | str join (char newline) | save ($bin | path join scutil)
    ^chmod +x ($bin | path join ipconfig) ($bin | path join scutil)
    let child_path = [$bin $env.PATH] | str join (char esep)
    let command = $'def uname [] { {kernel-name: "Darwin"} }; def --wrapped "http get" [...args] { {ip: "198.51.100.2", city: "Example", region: "Test", country: "ZZ"} }; source "($SCRIPT)"; main'
    let result = (with-env {PATH: $child_path} { ^$NU --commands $command | complete })
    assert equal $result.exit_code 0 $result.stderr
    assert str contains $result.stdout '198.51.100.2'
    assert str contains $result.stdout '192.0.2.10'
    assert str contains $result.stdout 'Example, Test, ZZ'
    assert str contains $result.stdout '100.64.0.1 → AdGuard'
    rm --permanent --recursive $root
}

def test-help-does-not-fetch-network-data []: nothing -> nothing {
    let result = (^$NU $SCRIPT --help | complete)
    assert equal $result.exit_code 0 $result.stderr
}
