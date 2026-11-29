use std/assert

export def "http post" [
    url: string
    body: string
    --content-type: string
    --full
    --allow-errors
    --raw
    --max-time: duration
]: nothing -> record {
    if $env.CLI_TEST_HTTP_STATUS == 'transport-error' {
        return (open /synthetic-missing-notification-response)
    }
    assert ($full and $allow_errors and $raw)
    assert ($max_time != null and $max_time == 10sec)
    assert ($content_type != null and $content_type == 'application/json')
    let request = {url: $url, body: ($body | from json)} | to nuon
    $"($request)\n" | save --append $env.CLI_TEST_HTTP_REQUESTS
    {
        status: ($env.CLI_TEST_HTTP_STATUS | into int)
        body: 'synthetic private response'
    }
}

# Run the notification CLI with a mocked HTTP client.
def main [
    --json-errors # Enable the CLI's JSON error output.
]: nothing -> nothing {
    source notify.nu
    main all --title "Café backup" --message "Backup finished." --json-errors=$json_errors
}
