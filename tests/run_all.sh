#!/bin/bash
# venvctl behaviour tests. Creates temporary virtual environments only.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="${ROOT}/src/venvctl"
BASH_BIN="/bin/bash"
FAIL=0
PASS=0
WORK=""
RUN_STATUS=0
RUN_OUT=""
RUN_ERR=""

export NO_COLOR=1
unset VIRTUAL_ENV || true

say() { printf '%s\n' "$1"; }

assert_eq() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        PASS=$((PASS + 1))
        printf '  PASS: %s\n' "$desc"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL: %s\n        expected: [%s]\n        actual:   [%s]\n' "$desc" "$expected" "$actual"
    fi
}

assert_ok() {
    local desc="$1" status="$2"
    assert_eq "$desc" "0" "$status"
}

assert_contains() {
    local desc="$1" needle="$2" haystack="$3"
    if printf '%s' "$haystack" | grep -F -q -- "$needle"; then
        PASS=$((PASS + 1))
        printf '  PASS: %s\n' "$desc"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL: %s\n        missing: [%s]\n' "$desc" "$needle"
    fi
}

assert_semver_line() {
    local desc="$1" text="$2" status
    printf '%s\n' "$text" | grep -E -q '^venvctl [0-9]+\.[0-9]+\.[0-9]+$'
    status=$?
    assert_ok "$desc" "$status"
}

run_tool() {
    local err_file
    RUN_STATUS=0
    err_file="$(mktemp)"
    RUN_OUT="$("$BASH_BIN" "$SCRIPT" "$@" 2>"$err_file")" || RUN_STATUS=$?
    RUN_ERR="$(cat "$err_file")"
    rm -f "$err_file"
}

cleanup() {
    if [ -n "${WORK}" ]; then
        rm -rf "$WORK"
    fi
}

trap cleanup EXIT

test_help_version() {
    say "help and version"
    run_tool
    assert_ok "default help exit" "$RUN_STATUS"
    assert_eq "default help stderr empty" "" "$RUN_ERR"
    assert_contains "default help names create" "create" "$RUN_OUT"
    assert_semver_line "default help version shape" "$(printf '%s\n' "$RUN_OUT" | head -n 1)"

    run_tool help
    assert_ok "help exit" "$RUN_STATUS"
    assert_contains "help names doctor" "doctor" "$RUN_OUT"

    run_tool version
    assert_ok "version exit" "$RUN_STATUS"
    assert_eq "version stderr empty" "" "$RUN_ERR"
    assert_semver_line "version shape" "$RUN_OUT"

    run_tool --version
    assert_ok "long version exit" "$RUN_STATUS"
    assert_semver_line "long version shape" "$RUN_OUT"
}

test_usage_errors() {
    local project
    say "usage errors"
    project="${WORK}/usage"
    mkdir -p "$project"

    run_tool nosuch
    assert_eq "unknown command" "1" "$RUN_STATUS"
    assert_contains "unknown command message" "Unknown command: nosuch" "$RUN_ERR"

    run_tool create --not-a-flag -d "$project"
    assert_eq "unknown option" "1" "$RUN_STATUS"
    assert_contains "unknown option message" "Unknown option: --not-a-flag" "$RUN_ERR"

    run_tool create -d
    assert_eq "missing directory" "1" "$RUN_STATUS"
    assert_contains "missing directory message" "Missing directory." "$RUN_ERR"

    run_tool create -n 'a/b' -d "$project"
    assert_eq "invalid name" "1" "$RUN_STATUS"
    assert_contains "invalid name message" "Invalid environment directory name." "$RUN_ERR"

    run_tool inspect -d "${WORK}/missing-project"
    assert_eq "missing project" "1" "$RUN_STATUS"
    assert_contains "missing project message" "Project directory does not exist:" "$RUN_ERR"

    run_tool create -b nope -d "$project"
    assert_eq "bad backend" "1" "$RUN_STATUS"
    assert_contains "bad backend message" "Unsupported backend: nope" "$RUN_ERR"

    run_tool list --root "${WORK}/missing-root"
    assert_eq "missing root" "1" "$RUN_STATUS"
    assert_contains "missing root message" "Search directory does not exist:" "$RUN_ERR"
}

test_environment_lifecycle() {
    local project env_path other link_project doctor_plain
    say "environment lifecycle"
    project="${WORK}/proj"
    other="${WORK}/other"
    link_project="${WORK}/linked"
    mkdir -p "$project" "$other" "$link_project"

    run_tool create -d "$project"
    assert_ok "create exit" "$RUN_STATUS"
    assert_contains "create success" "Virtual environment created." "$RUN_OUT"
    assert_contains "create backend" "venv" "$RUN_OUT"
    env_path="${project}/.venv"
    if [ -f "${env_path}/pyvenv.cfg" ]; then
        PASS=$((PASS + 1))
        printf '  PASS: %s\n' "pyvenv.cfg exists"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL: %s\n' "pyvenv.cfg exists"
        return
    fi

    run_tool create -d "$project"
    assert_eq "create refuses existing" "1" "$RUN_STATUS"
    assert_contains "existing path message" "Path already exists:" "$RUN_ERR"

    run_tool inspect -d "$project"
    assert_ok "inspect exit" "$RUN_STATUS"
    assert_contains "inspect heading" "Virtual Environment Information" "$RUN_OUT"
    assert_contains "inspect location" "$env_path" "$RUN_OUT"
    assert_contains "inspect inactive" "No" "$RUN_OUT"

    run_tool activate -d "$project"
    assert_ok "activate exit" "$RUN_STATUS"
    assert_eq "activate stderr empty" "" "$RUN_ERR"
    assert_contains "activate source" "source " "$RUN_OUT"
    assert_contains "activate path" "${env_path}/bin/activate" "$RUN_OUT"

    run_tool packages -d "$project"
    assert_ok "packages exit" "$RUN_STATUS"
    assert_contains "packages heading" "Installed Packages" "$RUN_OUT"

    run_tool freeze -d "$project"
    assert_ok "freeze exit" "$RUN_STATUS"

    run_tool doctor -d "$project"
    assert_ok "doctor exit" "$RUN_STATUS"
    assert_contains "doctor healthy" "Environment is healthy." "$RUN_OUT"
    assert_contains "doctor requirements" "[ OK ] No broken requirements found." "$RUN_OUT"
    assert_contains "doctor dependencies" "[ OK ] No broken package dependencies." "$RUN_OUT"
    doctor_plain="$(printf '%s\n' "$RUN_OUT" | grep -E -v '^$' | grep -E -v '^Virtual Environment Health Check$' | grep -E -v '^\[[A-Z ]+\] ' || true)"
    assert_eq "doctor status lines prefixed" "" "$doctor_plain"

    run_tool list --root "$WORK"
    assert_ok "list exit" "$RUN_STATUS"
    assert_contains "list finds env" "$env_path" "$RUN_OUT"
    assert_contains "list count" "Found 1 virtual environment(s)." "$RUN_OUT"

    run_tool stats --root "$WORK"
    assert_ok "stats exit" "$RUN_STATUS"
    assert_contains "stats count" "1" "$RUN_OUT"
    assert_contains "stats path" "$env_path" "$RUN_OUT"

    mkdir -p "${WORK}/empty-search"
    run_tool list --root "${WORK}/empty-search"
    assert_ok "empty list exit" "$RUN_STATUS"
    assert_contains "empty list count" "Found 0 virtual environment(s)." "$RUN_OUT"

    printf 'n\n' | "$BASH_BIN" "$SCRIPT" delete -d "$project" >/dev/null
    status=$?
    assert_eq "delete cancel" "1" "$status"
    if [ -d "$env_path" ]; then
        PASS=$((PASS + 1))
        printf '  PASS: %s\n' "cancel keeps environment"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL: %s\n' "cancel keeps environment"
    fi

    VIRTUAL_ENV="$env_path" "$BASH_BIN" "$SCRIPT" delete --force -d "$project" >/dev/null 2>"${WORK}/active.err"
    status=$?
    unset VIRTUAL_ENV || true
    assert_eq "delete active" "1" "$status"
    assert_contains "delete active message" "Deactivate the environment before deleting it." "$(cat "${WORK}/active.err")"
    rm -f "${WORK}/active.err"

    run_tool create -d "$other" -n ".venv"
    assert_ok "other create" "$RUN_STATUS"
    ln -s "${other}/.venv" "${link_project}/.venv"
    run_tool delete --force -d "$link_project"
    assert_eq "delete symlink" "1" "$RUN_STATUS"
    assert_contains "symlink message" "Refusing to delete a symbolic link." "$RUN_ERR"
    if [ -L "${link_project}/.venv" ]; then
        PASS=$((PASS + 1))
        printf '  PASS: %s\n' "symlink remains"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL: %s\n' "symlink remains"
    fi

    run_tool delete --force -d "$project"
    assert_ok "delete force" "$RUN_STATUS"
    assert_contains "delete success" "Virtual environment deleted." "$RUN_OUT"
    if [ ! -e "$env_path" ]; then
        PASS=$((PASS + 1))
        printf '  PASS: %s\n' "environment removed"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL: %s\n' "environment removed"
    fi

    run_tool create -d "$project"
    assert_ok "recreate" "$RUN_STATUS"
    run_tool rebuild --force -d "$project"
    assert_ok "rebuild" "$RUN_STATUS"
    assert_contains "rebuild success" "Virtual environment rebuilt." "$RUN_OUT"
    if [ -f "${env_path}/pyvenv.cfg" ]; then
        PASS=$((PASS + 1))
        printf '  PASS: %s\n' "rebuilt environment exists"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL: %s\n' "rebuilt environment exists"
    fi
}

command -v python3 >/dev/null 2>&1 || {
    printf 'python3 is required\n' >&2
    exit 1
}

WORK="$(mktemp -d)"
test_help_version
test_usage_errors
test_environment_lifecycle

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
if [ "$FAIL" -ne 0 ]; then
    exit 1
fi
