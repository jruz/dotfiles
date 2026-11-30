use std/assert

const SCRIPT = path self git-hook-pre-commit.nu

def test-pre-commit-blocks-staged-env-files-in-temporary-repository []: nothing -> nothing {
    let repository = mktemp --directory
    cd $repository
    with-env {GIT_CONFIG_NOSYSTEM: '1' GIT_CONFIG_GLOBAL: '/dev/null'} {
        hide-env --ignore-errors GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_OBJECT_DIRECTORY_RELATIVE GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT GIT_PREFIX GIT_NAMESPACE GIT_SHALLOW_FILE
        ^git init --quiet
        ^git config user.email test@example.invalid
        ^git config user.name Test
        touch .env
        ^git add .env
    }
    let result = with-env {GIT_CONFIG_NOSYSTEM: '1' GIT_CONFIG_GLOBAL: '/dev/null'} {
        hide-env --ignore-errors GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_OBJECT_DIRECTORY_RELATIVE GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT GIT_PREFIX GIT_NAMESPACE GIT_SHALLOW_FILE
        ^nu $SCRIPT | complete
    }
    assert equal $result.exit_code 1
    assert str contains $result.stderr 'Env file: .env'
    cd ($repository | path dirname)
    rm --recursive --force $repository
}
