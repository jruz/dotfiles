use std/assert
use cli-lint-regression-fixtures.nu [fixture invoke]

def test-commit-runs-through-stow-symlink []: nothing -> nothing {
    const ENTRYPOINT = path self | path dirname | path dirname | path join home .local bin ',commit'
    let root = mktemp --directory
    let binary = ($root | path join ',commit')
    ^ln -s $ENTRYPOINT $binary
    let result = with-env {HOME: $root} {
        cd /
        ^nu $binary --help | complete
    }
    rm --permanent --recursive $root
    assert equal $result.exit_code 0 $result.stderr
    assert str contains $result.stdout 'commit through Codex (default)'
}

def test-commit-preserves-success-and-original-failure []: nothing -> nothing {
    let root = fixture [gum]
    let skill = $root | path join .pi agent skills commit
    mkdir $skill
    "Synthetic skill" | save ($skill | path join SKILL.md)
    let success = with-env {HOME: $root} {
        invoke $root {command: ',commit', arguments: [], mode: success}
    }
    assert equal $success.exit_code 0 $success.stderr
    assert str contains $success.stdout "Synthetic commit"
    let failure = with-env {HOME: $root} {
        invoke $root {command: ',commit', arguments: [], mode: failure}
    }
    assert ($failure.exit_code != 0)
    assert str contains $failure.stderr "synthetic gum failure"
    rm --recursive $root
}
