use std/assert
use cli-lint-regression-fixtures.nu [fixture invoke]

def test-herdr-title-preserves-original-app-failure []: nothing -> nothing {
    let root = fixture [herdr-app]
    let failure = invoke $root {command: ',herdr-title', arguments: [Title], mode: failure}
    assert ($failure.exit_code != 0)
    assert str contains $failure.stderr "synthetic herdr-app failure"
    let empty = invoke $root {command: ',herdr-title', arguments: [''], mode: success}
    assert equal $empty.exit_code 1
    assert str contains $empty.stderr "provide a non-empty title"
    rm --recursive $root
}
