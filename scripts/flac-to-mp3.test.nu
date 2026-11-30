use std/assert
use cli-lint-regression-fixtures.nu [fixture invoke]

def test-flac-converter-keeps-parallel-conversion-and-plain-logs []: nothing -> nothing {
    let root = fixture [ffmpeg]
    "track" | save ($root | path join first.flac)
    "track" | save ($root | path join second.flac)
    let result = invoke $root {command: ',flac-to-mp3', arguments: [$root], mode: success}
    assert equal $result.exit_code 0 $result.stderr
    assert str contains $result.stdout "Converted 2 files"
    assert str contains $result.stderr "Converting"
    assert not ($result.stderr | str contains "SeverityText")
    assert equal (glob ($root | path join mp3 '*.mp3') | length) 2
    rm --recursive $root
}

def test-flac-converter-reports-validation-and-command-failures []: nothing -> nothing {
    let root = fixture [ffmpeg]
    let empty = invoke $root {command: ',flac-to-mp3', arguments: [$root], mode: success}
    assert equal $empty.exit_code 1
    assert str contains $empty.stderr "no FLAC files"
    "track" | save ($root | path join track.flac)
    let failure = invoke $root {command: ',flac-to-mp3', arguments: [$root], mode: failure}
    assert ($failure.exit_code != 0)
    assert str contains $failure.stderr "synthetic ffmpeg failure"
    "existing" | save ($root | path join mp3 track.mp3)
    let collision = invoke $root {command: ',flac-to-mp3', arguments: [$root], mode: success}
    assert equal $collision.exit_code 1
    assert str contains $collision.stderr "output already exists"
    assert equal (open --raw ($root | path join mp3 track.mp3)) existing
    rm --recursive $root
}
