use std/assert
use cli-lint-regression-fixtures.nu [fixture invoke]

def test-window-picker-preserves-cancellation-and-selection []: nothing -> nothing {
    let root = fixture [tmux fzf]
    let canceled = invoke $root {
        command: tmux-window-picker
        arguments: ['100']
        mode: cancel
    }
    assert equal $canceled.exit_code 0 $canceled.stderr
    assert not ($root | path join actions | path exists)
    let popup = invoke $root {
        command: tmux-window-picker
        arguments: [open client '100']
        mode: cancel
    }
    assert equal $popup.exit_code 0 $popup.stderr
    let selected = invoke $root {
        command: tmux-window-picker
        arguments: ['100']
        mode: success
    }
    assert equal $selected.exit_code 0 $selected.stderr
    assert str contains (open --raw ($root | path join actions)) select-window
    assert str contains (open --raw ($root | path join actions)) switch-client
    rm --recursive $root
}

def test-window-picker-preserves-preview-and-command-diagnostics []: nothing -> nothing {
    let root = fixture [tmux]
    let preview = invoke $root {
        command: tmux-window-picker
        arguments: [preview '%1']
        mode: success
    }
    assert equal $preview.exit_code 0 $preview.stderr
    assert equal $preview.stdout "Synthetic preview"
    let failure = invoke $root {
        command: tmux-window-picker
        arguments: [preview '%1']
        mode: failure
    }
    assert ($failure.exit_code != 0)
    assert str contains $failure.stderr "synthetic tmux failure"
    rm --recursive $root
}
