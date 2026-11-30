use std/assert
use cli-lint-regression-fixtures.nu [fixture invoke]

def git-fixture []: nothing -> path {
    let root = fixture []
    cd $root
    ^git init --quiet
    ^git config user.name Test
    ^git config user.email test@example.invalid
    ^git config commit.gpgsign false
    ^git config core.hooksPath /dev/null
    "original" | save original.txt
    ^git add original.txt
    ^git commit --quiet --message "Initial fixture"
    $root
}

def test-gs-preserves-renames-passthrough-and-errors []: nothing -> nothing {
    let root = git-fixture
    let original = pwd
    cd $root
    ^git mv original.txt renamed.txt
    "untracked" | save untracked.txt
    let grouped = invoke $root {command: gs, arguments: [], mode: success}
    assert equal $grouped.exit_code 0 $grouped.stderr
    assert str contains $grouped.stdout "original.txt → renamed.txt"
    assert str contains $grouped.stdout "untracked.txt"
    let passthrough = invoke $root {command: gs, arguments: [--short], mode: success}
    assert equal $passthrough.exit_code 0 $passthrough.stderr
    assert str contains $passthrough.stdout "R  original.txt -> renamed.txt"
    let invalid = invoke $root {
        command: gs
        arguments: [--invalid-status-flag]
        mode: success
    }
    assert ($invalid.exit_code != 0)
    assert str contains $invalid.stderr "unknown option"
    cd $original
    rm --recursive $root
}
