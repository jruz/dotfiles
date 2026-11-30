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

def test-gl-preserves-log-output-and-diagnostics []: nothing -> nothing {
    let root = git-fixture
    let original = pwd
    cd $root
    let commits = invoke $root {command: gl, arguments: [], mode: success}
    assert equal $commits.exit_code 0 $commits.stderr
    assert str contains $commits.stdout "Initial fixture"
    let unsupported = invoke $root {command: gl, arguments: [--oneline], mode: success}
    assert equal $unsupported.exit_code 1
    assert str contains $unsupported.stderr "Git output format is unsupported"
    let failure = invoke $root {
        command: gl
        arguments: [nonexistent-revision]
        mode: success
    }
    assert ($failure.exit_code != 0)
    assert str contains $failure.stderr "unknown revision"
    cd $original
    rm --recursive $root
}
