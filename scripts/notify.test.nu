use std/assert

def notify-with-mock [status: string, flags: list<string>]: nothing -> record {
    const NOTIFY_MOCK = path self notify.mock.nu
    let requests = mktemp
    let result = with-env {
        NTFY_CHANNEL_MOBILE: test-mobile
        NTFY_CHANNEL_DESKTOP: test-desktop
        CLI_TEST_HTTP_STATUS: $status
        CLI_TEST_HTTP_REQUESTS: $requests
    } {
        ^nu $NOTIFY_MOCK ...$flags | complete
    }
    let recorded = open --raw $requests | lines | each {|line| $line | from nuon }
    rm --permanent $requests
    $result | insert requests $recorded
}

def test-notify-wrapper-delegates-from-any-working-directory []: nothing -> nothing {
    const WRAPPER = path self | path dirname | path dirname | path join home .local bin ',notify'
    let root = mktemp --directory
    let binary = ($root | path join ',notify')
    ^ln -s $WRAPPER $binary
    let result = with-env {HOME: $root} {
        cd /
        ^nu $binary invalid --title Title --message Message | complete
    }
    rm --permanent --recursive $root
    assert equal $result.exit_code 1
    assert str contains $result.stderr 'target must be mobile, desktop, or all'
}

def test-notify-publishes-title-and-message-to-both-topics []: nothing -> nothing {
    let result = notify-with-mock '200' []
    assert equal $result.exit_code 0 $result.stderr
    assert equal $result.stdout ''
    assert equal $result.requests [
        {
            url: 'https://ntfy.sh'
            body: {topic: test-mobile, title: 'Café backup', message: 'Backup finished.'}
        }
        {
            url: 'https://ntfy.sh'
            body: {topic: test-desktop, title: 'Café backup', message: 'Backup finished.'}
        }
    ]
}

def test-notify-reports-http-rejections []: nothing -> nothing {
    let plain = notify-with-mock '429' []
    assert equal $plain.exit_code 22
    assert str contains $plain.stderr 'HTTP 429'
    assert equal $plain.stdout ''
    let json = notify-with-mock '503' [--json-errors]
    assert equal $json.exit_code 22
    assert equal ($json.stdout | from json) {http_status: 503}
    assert equal $json.stderr ''
    assert equal ($json.requests | length) 1
}

def test-notify-preserves-unexpected-errors-in-json-mode []: nothing -> nothing {
    let result = notify-with-mock transport-error [--json-errors]
    assert equal $result.exit_code 1
    assert str contains $result.stderr synthetic-missing-notification-response
}
