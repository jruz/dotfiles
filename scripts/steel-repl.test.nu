use std/assert

const REPL = path self | path dirname | path join steel-repl.scm

def test-steel-repl-retains-definitions-and-evaluates-multiple-forms []: nothing -> nothing {
    let input = '(begin
  (define (square x) (* x x))
  (square 9))
(square 3)
'
    let result = ($input | ^steel $REPL | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert equal $result.stdout "81\nsteel> 9\nsteel> "
}

def test-steel-repl-reports-errors-and-continues []: nothing -> nothing {
    let input = "(/ 1 0)\n(+ 1 2)\n"
    let result = ($input | ^steel $REPL | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert ($result.stdout | str contains 'division by zero')
    assert ($result.stdout | str ends-with "steel> 3\nsteel> ")
}

def test-steel-repl-loads-files-into-the-session []: nothing -> nothing {
    let root = mktemp --directory
    let source = $root | path join example.scm
    '(define answer 42)' | save $source
    let quoted = $source | to json
    let input = $"\(load ($quoted)\)\nanswer\n"
    let result = ($input | ^steel $REPL | complete)
    rm --recursive --permanent $root
    assert equal $result.exit_code 0 $result.stderr
    assert equal $result.stdout "#<void>\nsteel> 42\nsteel> "
}

def test-steel-repl-prints-void-results-and-ends-on-eof []: nothing -> nothing {
    let input = '(define answer 42)'
    let result = ($input | ^steel $REPL | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert equal $result.stdout "#<void>\nsteel> "
}
