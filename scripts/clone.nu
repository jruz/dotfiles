#!/usr/bin/env nu

# Clone a jruz GitHub repository under ~/dev/projects with a main worktree.
def main [
    project: path # Repository name
]: nothing -> nothing {
    use std/assert
    assert ($project =~ '^[A-Za-z0-9._-]+$') 'Pass a repository name, not a path.'
    let destination = ($env.HOME | path join dev projects $project)
    ^mkdir -- $destination
    cd $destination
    ^git clone --bare --branch main $"ssh://git@github.com/jruz/($project).git" .git
    ^git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
    ^git fetch origin
    ^git worktree add main main
    ^git -C main branch --set-upstream-to=origin/main main
}
