use std/assert

const SCRIPT = path self | path dirname | path join tmux-center-zoom.nu
const NU = $nu.current-exe

def test-resize-restores-centered-margins-through-tmux-contract []: nothing -> nothing {
    let root = (mktemp --directory | path expand)
    let bin = ($root | path join bin)
    mkdir $bin
    [
        '#!/bin/sh'
        'case "$1" in'
        '  show-options) case "$7" in @center-zoom-window) printf "@3\n" ;; @center-zoom-pane) printf "%s\n" "%p1" ;; @center-zoom-left) printf "%s\n" "%p2" ;; @center-zoom-right) printf "%s\n" "%p3" ;; esac ;;'
        '  display-message) printf "100\n" ;;'
        '  resize-pane) echo "$*" >> "$MOCK_CALLS" ;;'
        'esac'
    ] | str join (char newline) | save ($bin | path join tmux)
    ^chmod +x ($bin | path join tmux)
    let calls = ($root | path join calls)
    let child_path = [$bin $env.PATH] | str join (char esep)
    let result = (with-env {PATH: $child_path, MOCK_CALLS: $calls} {
        ^$NU $SCRIPT resize %placeholder | complete
    })
    assert equal $result.exit_code 0 $result.stderr
    assert equal (open --raw $calls | lines) ['resize-pane -t %p2 -x 25' 'resize-pane -t %p3 -x 25']
    rm --permanent --recursive $root
}
