use _path.nu
use _env-load.nu
source _env-vars.nu

if $nu.os-info.name == "linux" and ($env.SSH_AUTH_SOCK? | is-empty) {
  let directory = ($env.HOME | path join .ssh)
  let socket = ($directory | path join agent.sock)
  let status = (with-env {SSH_AUTH_SOCK: $socket} { ^ssh-add -l | complete })
  if $status.exit_code == 2 {
    ^mkdir --parents --mode=700 $directory
    if ($socket | path type) == "socket" {
      rm --permanent $socket
    }
    let startup = (^ssh-agent -a $socket)
    $startup | ignore
  }
  $env.SSH_AUTH_SOCK = $socket
}

if (which fzf | length) > 0 {
  use _fzf.nu
}


use _direnv.nu *

if (which starship | length) > 0 {
  source _starship.nu
}

let zoxide_cache = $"($env.HOME)/.cache/zoxide-init.nu"
if (which zoxide | length) > 0 {
  ^zoxide init nushell | save --force $zoxide_cache
} else {
  "" | save --force $zoxide_cache
}
