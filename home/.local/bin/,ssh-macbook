#!/usr/bin/env nu
use std/log

const SELF = path self

def connect [args: list<string>]: nothing -> nothing {
    with-env {SSH_ASKPASS: $SELF SSH_ASKPASS_REQUIRE: force} {
        ^,secrets ssh macbook ...$args
    }
}

# SSH into the macbook, unlocking the key with MACBOOK_KEY from ,secrets
def --wrapped main [
    --command: string # Run a Nushell command with the MacBook login environment
    ...args: string # Arguments passed to ssh
]: nothing -> oneof<nothing, string> {
    if $env.SSH_ASKPASS? != $SELF {
        if $command == null {
            connect $args
        } else {
            let source = ($command | to json --raw)
            connect ($args | append $"^/run/current-system/sw/bin/nu --login --commands ($source)")
        }
        return
    }
    if "MACBOOK_KEY" not-in $env {
        log error "MACBOOK_KEY is not set. Add it with just sops::add MACBOOK_KEY."
        exit 1
    }
    $env.MACBOOK_KEY
}
