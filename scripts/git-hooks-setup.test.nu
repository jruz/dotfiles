use std/assert

const SCRIPT = path self git-hooks-setup.nu

def test-hooks-setup-configures-the-current-repository []: nothing -> nothing {
    let repository = mktemp --directory
    cd $repository
    with-env {GIT_CONFIG_NOSYSTEM: '1' GIT_CONFIG_GLOBAL: '/dev/null'} {
        hide-env --ignore-errors GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_OBJECT_DIRECTORY_RELATIVE GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT GIT_PREFIX GIT_NAMESPACE GIT_SHALLOW_FILE
        ^git init --quiet
    }
    let result = with-env {GIT_CONFIG_NOSYSTEM: '1' GIT_CONFIG_GLOBAL: '/dev/null'} {
        hide-env --ignore-errors GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_OBJECT_DIRECTORY_RELATIVE GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT GIT_PREFIX GIT_NAMESPACE GIT_SHALLOW_FILE
        ^nu $SCRIPT | complete
    }
    assert equal $result.exit_code 0
    assert equal (with-env {GIT_CONFIG_NOSYSTEM: '1' GIT_CONFIG_GLOBAL: '/dev/null'} {
        hide-env --ignore-errors GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_OBJECT_DIRECTORY_RELATIVE GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT GIT_PREFIX GIT_NAMESPACE GIT_SHALLOW_FILE
        ^git config --get core.hooksPath | str trim
    }) '.githooks'
    cd ($repository | path dirname)
    rm --recursive --force $repository
}
