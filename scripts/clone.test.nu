use std/assert

def test-clone-worktree []: nothing -> nothing {
    let clone = ('home/.local/bin/,clone' | path expand)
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
    ^$clone example
    assert not ('example' | path exists)
    let escape = (^$clone '../outside' | complete)
    assert not equal $escape.exit_code 0
    assert not ('dev/outside' | path exists)
    cd dev/projects
    let bare = ^git -C example rev-parse --is-bare-repository
    assert equal $bare 'true'
    let status = ^git -C example/main status --short --branch
    assert equal $status '## main...origin/main'
    mkdir existing
    let retry = (^$clone existing | complete)
    assert not equal $retry.exit_code 0
    assert not ('existing/.git' | path exists)
    cd $original
    rm --recursive $root
}
