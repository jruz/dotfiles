use std/assert

const SCRIPT = path self | path dirname | path join projects-clean.nu
const NU = $nu.current-exe

def test-preview-and-delete-by-language []: nothing -> nothing {
    let home = (mktemp --directory | path expand)
    let projects = ($home | path join dev projects)
    let node = ($projects | path join 'node project' node_modules)
    let rust = ($projects | path join rust target)
    let unrelated = ($projects | path join other target)
    let hidden = ($projects | path join .hidden node_modules)
    let git = ($projects | path join .git node_modules)
    mkdir $node $rust $unrelated $hidden $git
    '' | save ($projects | path join rust Cargo.toml)
    for selection in [
        [
            node
            [$hidden $node]
        ]
        [
            rust
            [$rust]
        ]
    ] {
        let language = ($selection | first)
        let paths = ($selection | last | sort)
        let preview = (with-env {HOME: $home} { ^$NU $SCRIPT $language --dry-run | complete })
        assert equal $preview.exit_code 0 $preview.stderr
        assert equal ($preview.stdout | lines | each { path expand } | sort) $paths
        for path in $paths { assert ($path | path exists) }
        let deleted = (with-env {HOME: $home} { ^$NU $SCRIPT $language | complete })
        assert equal $deleted.exit_code 0 $deleted.stderr
        for path in $paths { assert not ($path | path exists) }
    }
    assert ($unrelated | path exists)
    assert ($git | path exists)
    rm --permanent --recursive $home
}

def test-rejects-unknown-language []: nothing -> nothing {
    let result = (^$NU $SCRIPT python --dry-run | complete)
    assert ($result.exit_code != 0)
    assert str contains $result.stderr 'Choose node or rust.'
}
