use std/assert

def test-bare-worktree []: nothing -> nothing {
    let bare = ('home/.local/bin/,bare' | path expand)
    let original = pwd
    let root = mktemp --directory
    cd $root
    mkdir dev/projects
    load-env {
        HOME: $root
        GIT_CONFIG_GLOBAL: ($root | path join gitconfig)
        GIT_ALLOW_PROTOCOL: 'file'
    }
    ^git config --global $"url.($root)/source.insteadOf" ssh://git@github.com/jruz/example.git
    ^git init --initial-branch main source
    ^git -C source -c user.name=Test -c user.email=test@example.invalid commit --allow-empty --message initial
    ^$bare fresh
    let empty = ^git -C dev/projects/fresh rev-parse --is-bare-repository
    assert equal $empty 'true'
    let branch = ^git -C dev/projects/fresh/main status --short --branch
    assert equal $branch '## No commits yet on main'
    ^$bare --clone example
    assert not ('example' | path exists)
    let escape = (^$bare '../outside' | complete)
    assert not equal $escape.exit_code 0
    assert not ('dev/outside' | path exists)
    cd dev/projects
    let cloned = ^git -C example rev-parse --is-bare-repository
    assert equal $cloned 'true'
    let status = ^git -C example/main status --short --branch
    assert equal $status '## main...origin/main'
    mkdir existing
    let retry = (^$bare existing | complete)
    assert not equal $retry.exit_code 0
    assert not ('existing/.git' | path exists)
    cd $original
    rm --recursive $root
}
