if [ "$(uname)" != Darwin ] && [ -z "${SSH_AUTH_SOCK:-}" ]; then
  export SSH_AUTH_SOCK="$HOME/.ssh/agent.sock"
  if ssh-add -l >/dev/null 2>&1; then
    :
  elif [ "$?" -eq 2 ]; then
    mkdir -p -m 700 "$HOME/.ssh" || return
    if [ -S "$SSH_AUTH_SOCK" ]; then
      rm -- "$SSH_AUTH_SOCK" || return
    fi
    ssh-agent -a "$SSH_AUTH_SOCK" >/dev/null
  fi
fi
