#!/usr/bin/env bash
# Usage:
#   lint.sh                 staged changes (pre-commit)
#   lint.sh --range <base>  changes in <base>...HEAD (pre-push / MR pipeline)
#   lint.sh --all           everything (main branch, scheduled CI)

set -Eeuo pipefail
export PYTHONWARNINGS='ignore:DSA is deprecated'

die() { printf '%s\n' "$*" >&2; exit 1; }

(( BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 4) )) ||
    die 'Bash >= 4.4 is required.'

SCRIPT_PATH="$(realpath "${BASH_SOURCE[0]}")"
ROOT_DIR="$(git rev-parse --show-toplevel)"
cd "$ROOT_DIR"
SELF="${SCRIPT_PATH#"$(pwd -P)"/}"

TF_ROOTS=(terraform/bootstrap terraform/infrastructure)

MODE=staged
BASE=''
case "${1:-}" in
    '')      ;;
    --all)   MODE=all ;;
    --range) MODE=range; BASE="${2:?--range requires a base ref}" ;;
    *)       die "Unknown argument: $1" ;;
esac

# --- Change detection -------------------------------------------------------

TMP_LIST="$(mktemp)"
trap 'rm -f "$TMP_LIST"' EXIT

# --no-renames reports a rename as delete + add, so both sides are mapped.
# Deletions are kept on purpose: removing a file can break a module or playbook.
# A temp file (not process substitution) lets set -e see git failures.
case "$MODE" in
    staged) git diff --cached --name-only --no-renames -z >"$TMP_LIST" ;;
    range)  git diff --name-only --no-renames -z "$BASE...HEAD" -- >"$TMP_LIST" ;;
    all)    : >"$TMP_LIST" ;;
esac
mapfile -d '' -t CHANGED <"$TMP_LIST"

# --- Path -> check mapping --------------------------------------------------

declare -A TF_SELECTED=()
YAML_FILES=()
YAML_ALL=0
ANSIBLE=0
FULL=0

select_all_tf() {
    local root
    for root in "${TF_ROOTS[@]}"; do TF_SELECTED["$root"]=1; done
}

[[ "$MODE" == all ]] && FULL=1

for path in "${CHANGED[@]}"; do
    # A change to the linter itself invalidates every previous result.
    [[ "$path" == "$SELF" ]] && FULL=1

    case "$path" in
        terraform/bootstrap/*)      TF_SELECTED[terraform/bootstrap]=1 ;;
        terraform/infrastructure/*) TF_SELECTED[terraform/infrastructure]=1 ;;
        # Shared modules, templates, etc.: consumers unknown, check all roots.
        terraform/*|.tflint.hcl)    select_all_tf ;;
    esac

    case "$path" in
        ansible/*|ansible.cfg) ANSIBLE=1 ;;
    esac

    case "$path" in
        .yamllint) YAML_ALL=1 ;;
        ansible/*.yml|ansible/*.yaml)
            if [[ -f "$path" ]]; then YAML_FILES+=("$path"); fi ;;
    esac
done

if (( FULL )); then
    select_all_tf
    YAML_ALL=1
    ANSIBLE=1
fi

# Fixed order, existing directories only.
TF_DIRS=()
for root in "${TF_ROOTS[@]}"; do
    if [[ -n "${TF_SELECTED[$root]:-}" && -d "$root" ]]; then
        TF_DIRS+=("$root")
    fi
done

if (( ${#TF_DIRS[@]} == 0 && ${#YAML_FILES[@]} == 0 && !YAML_ALL && !ANSIBLE )); then
    echo 'No lintable changes.'
    exit 0
fi

# --- Index/worktree consistency ---------------------------------------------

# Linters read the working tree, the commit takes the index. Refuse to lint
# if they differ inside a checked scope.
if [[ "$MODE" == staged ]]; then
    SCOPE=()
    (( ${#TF_DIRS[@]} )) && SCOPE+=(terraform .tflint.hcl)
    (( ANSIBLE || YAML_ALL )) && SCOPE+=(ansible ansible.cfg .yamllint)

    if (( ${#SCOPE[@]} )); then
        dirty="$(git diff --name-only -- "${SCOPE[@]}")"
        untracked="$(git ls-files --others --exclude-standard -- "${SCOPE[@]}")"
        if [[ -n "$dirty$untracked" ]]; then
            printf 'Unstaged or untracked files would skew the results:\n' >&2
            printf '%s\n' "$dirty" "$untracked" | sed '/^$/d; s/^/  /' >&2
            die 'Stage or stash them (git stash push --keep-index -u).'
        fi
    fi
fi

# --- Dependencies (only for selected checks) --------------------------------

require() {
    local cmd
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || die "Missing dependency: $cmd"
    done
}

if (( ANSIBLE || YAML_ALL || ${#YAML_FILES[@]} )); then
    VENV_DIR="$ROOT_DIR/ansible/.venv"
    [[ -f "$VENV_DIR/bin/activate" ]] ||
        die "Missing Python virtual environment: $VENV_DIR. Run \"make setup\"."
    # shellcheck disable=SC1091
    source "$VENV_DIR/bin/activate"
    require yamllint ansible-playbook
fi
(( ${#TF_DIRS[@]} )) && require terraform tflint

# --- Checks -----------------------------------------------------------------

FAILED=0

run_check() {
    local description="$1"
    shift
    printf '\n\033[1;34m==> %s\033[0m\n' "$description"
    if "$@"; then
        printf '\033[1;32m[OK]\033[0m %s\n' "$description"
    else
        printf '\033[1;31m[FAIL]\033[0m %s\n' "$description"
        FAILED=1
    fi
}

# Hooks export GIT_DIR/GIT_INDEX_FILE. Git-sourced modules fetched by
# "terraform init" must not inherit them.
clean_git_env() {
    env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE -u GIT_PREFIX "$@"
}

tf_check() {
    local dir="$1"
    # "&&" is required: set -e is inactive inside an "if" condition.
    echo '--- terraform init' &&
    clean_git_env terraform -chdir="$dir" init \
        -backend=false -input=false -lockfile=readonly &&
    echo '--- terraform validate' &&
    clean_git_env terraform -chdir="$dir" validate &&
    echo '--- tflint' &&
    clean_git_env tflint \
        --chdir="$dir" \
        --config="$ROOT_DIR/.tflint.hcl"
}

if (( ${#TF_DIRS[@]} )); then
    # Check only, never rewrite. Recursive fmt is cheap enough to run whole.
    run_check 'Terraform Format (fix: terraform fmt -recursive terraform/)' \
        terraform fmt -check -diff -recursive terraform/
    for dir in "${TF_DIRS[@]}"; do
        run_check "Terraform Validate + TFLint: $dir" tf_check "$dir"
    done
fi

if (( YAML_ALL )); then
    run_check 'YAML Lint (all)' yamllint -c .yamllint ansible/
elif (( ${#YAML_FILES[@]} )); then
    run_check 'YAML Lint (changed)' yamllint -c .yamllint -- "${YAML_FILES[@]}"
fi

if (( ANSIBLE )); then
    run_check 'Ansible Syntax' \
        ansible-playbook -i localhost, ansible/playbook.yml --syntax-check
fi

if (( FAILED )); then
    printf '\n\033[1;31mLint failed.\033[0m\n'
    exit 1
fi
printf '\n\033[1;32mAll checks passed.\033[0m\n'
