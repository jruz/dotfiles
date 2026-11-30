use std/assert

const SCRIPT = path self | path dirname | path join tmux-shortcuts.nu
const NU = $nu.current-exe

def test-help-is-available-for-non-executable-entry []: nothing -> nothing {
    let result = (^$NU $SCRIPT --help | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert str contains $result.stdout 'Usage:'
}
