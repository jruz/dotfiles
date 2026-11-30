use std/assert

const CONVERTER = path self | path dirname | path dirname | path join .claude skills starship convert-config

def test-starship-converter-replaces-icons-through-public-command []: nothing -> nothing {
    let root = mktemp --directory
    mkdir ($root | path join .claude skills starship) ($root | path join home .config)
    '{{ICON_OS_WINDOWS}}' | save ($root | path join .claude skills starship starship.toml)
    let original = pwd
    cd $root
    let result = (^nu $CONVERTER | complete)
    cd $original
    assert equal $result.exit_code 0 $result.stderr
    assert equal (open --raw ($root | path join home .config starship.toml)) (char --integer 0xF3B2)
    rm --recursive $root
}
