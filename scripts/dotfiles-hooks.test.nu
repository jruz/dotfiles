use std/assert

const HOOKS = path self | path dirname | path dirname | path join .githooks
const NU = $nu.current-exe

def test-post-merge-warns-only-for-plugin-declarations []: nothing -> nothing {
    let root = (mktemp --directory | path expand)
    let bin = ($root | path join bin)
    mkdir $bin
    '#!/bin/sh
printf "%s\n" "$CHANGED_FILE"
' | save ($bin | path join git)
    ^chmod +x ($bin | path join git)
    for changed in [
        'home/.config/nvim/init.lua'
        'home/.config/nvim/lua/plugins.lua'
        'home/.config/nvim/nvim-pack-lock.json'
        'home/.config/nvim/lua/plugin-list.lua.backup'
    ] {
        let result = (with-env {PATH: ([$bin ...$env.PATH] | str join (char esep)), CHANGED_FILE: $changed} {
            ^$NU ($HOOKS | path join post-merge) 0 | complete
        })
        assert equal $result.exit_code 0 $result.stderr
        assert equal $result.stdout ''
    }
    let plugins = (with-env {
        PATH: ([$bin ...$env.PATH] | str join (char esep))
        CHANGED_FILE: 'home/.config/nvim/lua/plugin-list.lua'
    } {
        ^$NU ($HOOKS | path join post-merge) 0 | complete
    })
    assert equal $plugins.exit_code 0 $plugins.stderr
    assert str contains $plugins.stdout 'just nvim-plugins-clean'
    rm --permanent --recursive $root
}

def test-active-post-merge-warns-for-darwin-files []: nothing -> nothing {
    let root = (mktemp --directory | path expand)
    let bin = ($root | path join bin)
    mkdir $bin
    '#!/bin/sh
printf "%s\n" "$CHANGED_FILE"
' | save ($bin | path join git)
    ^chmod +x ($bin | path join git)
    for changed in ['mac/nix-darwin/flake.nix' 'mac/nix-darwin/flake.lock'] {
        let result = (with-env {PATH: ([$bin ...$env.PATH] | str join (char esep)), CHANGED_FILE: $changed} {
            ^$NU ($HOOKS | path join post-merge) 0 | complete
        })
        assert equal $result.exit_code 0 $result.stderr
        assert str contains $result.stdout 'just nix-darwin::switch'
    }
    let unrelated = (with-env {
        PATH: ([$bin ...$env.PATH] | str join (char esep))
        CHANGED_FILE: 'scripts/example.nu'
    } {
        ^$NU ($HOOKS | path join post-merge) 0 | complete
    })
    assert equal $unrelated.exit_code 0 $unrelated.stderr
    assert equal $unrelated.stdout ''
    rm --permanent --recursive $root
}

def test-rebase-warns-once-for-darwin-files []: nothing -> nothing {
    let root = (mktemp --directory | path expand)
    let rewrite = ($HOOKS | path dirname | path join scripts git-hook-post-rewrite.nu)
    let result = (with-env {GIT_CONFIG_GLOBAL: '/dev/null', GIT_CONFIG_SYSTEM: '/dev/null'} {
        cd $root
        ^git init --initial-branch main
        ^git config user.name Test
        ^git config user.email test@example.com
        ^git config commit.gpgsign false
        ^git commit --allow-empty --message initial
        ^git switch --create feature
        'feature' | save feature.txt
        ^git add feature.txt
        ^git commit --message feature
        ^git switch main
        mkdir mac/nix-darwin
        '{}' | save mac/nix-darwin/flake.nix
        ^git add mac/nix-darwin/flake.nix
        ^git commit --message darwin
        ^git switch feature
        ^git config core.hooksPath $HOOKS
        ^git config hook.git-hook-post-rewrite.event post-rewrite
        ^git config hook.git-hook-post-rewrite.command $"'($NU)' '($rewrite)'"
        ^git rebase main | complete
    })
    assert equal $result.exit_code 0 $result.stderr
    let output = $result.stdout + $result.stderr
    let warnings = ($output | lines | where $it =~ 'just nix-darwin::switch')
    assert equal ($warnings | length) 1 $output
    rm --permanent --recursive $root
}
