export-env {
  if ('~/.env' | path expand | path exists) {
    load-env (
      open --raw ~/.env
        | lines
        | where $it !~ '^#'
        | compact --empty
        | split column --number 2 '=' key value
        | transpose --header-row --keep-last
        | into record
    )
  }
}
