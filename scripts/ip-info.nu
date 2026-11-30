#!/usr/bin/env nu
# vim: ft=nu

const ADGUARD_SERVERS = ["100.64.0.1" "100.64.0.2" "192.168.0.105"]

def is-osx []: nothing -> bool {
    (uname).kernel-name == "Darwin"
}

def fetch-json [url: string]: nothing -> record {
    http get --max-time 10sec --headers [Accept application/json] $url
}

def dns-provider [server: string]: nothing -> string {
    if $server in $ADGUARD_SERVERS { "AdGuard" } else { "not AdGuard" }
}

def main []: nothing -> record<"public ip": string, "local ip": string, location: string, dns: string> {
    let info = (fetch-json https://ipinfo.io)

    let local_ip = if (is-osx) {
        try { ^ipconfig getifaddr en0 | str trim } catch { try { ^ipconfig getifaddr en1 | str trim } catch { "not connected" } }
    } else {
        ^hostname -I | split row " " | first
    }

    let dns = if (is-osx) {
        ^scutil --dns | lines | str trim | parse "nameserver[0] : {server}" | first | get server
    } else {
        open /etc/resolv.conf | lines | parse "nameserver {server}" | first | get server
    }

    {
        "public ip": $info.ip
        "local ip": $local_ip
        location: $"($info.city), ($info.region), ($info.country)"
        dns: $"($dns) → (dns-provider $dns)"
    }
}
