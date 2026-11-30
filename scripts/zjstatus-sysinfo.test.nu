use std/assert

const SCRIPT = path self | path dirname | path join zjstatus-sysinfo.nu
const NU = $nu.current-exe

def test-renders-averaged-cpu-and-memory-from-system-contract []: nothing -> nothing {
    let command = $'def "sys mem" [] { {total: 100, available: 25} }; def "sys cpu" [--long] { [{cpu_usage: 10.0} {cpu_usage: 30.0}] }; source "($SCRIPT)"; main'
    let result = (^$NU --commands $command | complete)
    assert equal $result.exit_code 0 $result.stderr
    assert str contains $result.stdout '20%'
    assert str contains $result.stdout '75%'
}
