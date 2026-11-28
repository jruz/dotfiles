set working-directory := '../home/.config/secrets'

edit:
    sops edit secrets.sops.yaml

keys:
    #!/usr/bin/env nu
    (open --raw secrets.sops.yaml
        | from yaml
        | columns
        | where {|key| $key != 'sops' }
        | sort
        | str join (char newline))

add $KEY:
    #!/usr/bin/env nu
    use std/log
    if $env.KEY !~ '^[A-Z_][A-Z0-9_]*$' {
        log error 'Use an uppercase environment variable name'
        exit 1
    }
    if $env.KEY in (open --raw secrets.sops.yaml | from yaml | columns) {
        log error $"($env.KEY) exists. Use just sops::edit to change it."
        exit 1
    }
    let value = (^gum input
      --password
      --char-limit 0
      --prompt $"Value for ($env.KEY): ")
    let index = $"[($env.KEY | to json --raw)]"
    $value | to json --raw | ^sops set --value-stdin secrets.sops.yaml $index

unset $KEY:
    #!/usr/bin/env nu
    use std/log
    if $env.KEY !~ '^[a-zA-Z_][a-zA-Z0-9_]*$' or $env.KEY == 'sops' {
        log error 'Use an environment variable name other than sops'
        exit 1
    }
    let index = $"[($env.KEY | to json --raw)]"
    ^sops unset secrets.sops.yaml $index
