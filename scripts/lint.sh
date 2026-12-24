#!/usr/bin/env bash

set -Eeuo pipefail
export PYTHONWARNINGS='ignore:DSA is deprecated'

ROOT_DIR="$(git rev-parse --show-toplevel)"
cd "$ROOT_DIR"

# Activate Ansible virtual environment
VENV_DIR="$ROOT_DIR/ansible/.venv"

if [[ ! -f "$VENV_DIR/bin/activate" ]]; then
    printf 'Missing Python virtual environment: %s\n' "$VENV_DIR" >&2
    printf 'Run "make setup" first.\n' >&2
    exit 1
fi

source "$VENV_DIR/bin/activate"

FAILED=0

log() {
    printf '\n\033[1;34m==> %s\033[0m\n' "$1"
}

run_check() {
    local description="$1"
    shift

    log "$description"

    if "$@"; then
        printf '\033[1;32m[OK]\033[0m %s\n' "$description"
    else
        printf '\033[1;31m[FAIL]\033[0m %s\n' "$description"
        FAILED=1
    fi
}

# Check dependencies
REQUIRED_COMMANDS=(
    terraform
    tflint
    ansible-playbook
    yamllint
)

for cmd in "${REQUIRED_COMMANDS[@]}"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        printf 'Missing dependency: %s\n' "$cmd" >&2
        exit 1
    fi
done

# Terraform formatting
log "Terraform Format"
terraform fmt -recursive terraform/

# Terraform validation
for dir in terraform/bootstrap terraform/infrastructure; do
    if [[ -d "$dir" ]]; then
        log "Terraform Validation: $dir"

        terraform -chdir="$dir" init \
            -backend=false \
            -lockfile=readonly

        run_check "Terraform Validate: $dir" \
            terraform -chdir="$dir" validate

        run_check "TFLint: $dir" \
            tflint --chdir="$dir"
    fi
done

# YAML lint
run_check "YAML Lint" \
    yamllint -c .yamllint ansible/

# Ansible syntax
run_check "Ansible Syntax" \
    ansible-playbook \
    -i localhost, \
    ansible/playbook.yml \
    --syntax-check

if [[ "$FAILED" -ne 0 ]]; then
    printf '\n\033[1;31mLint failed.\033[0m\n'
    exit 1
fi

printf '\n\033[1;32mAll checks passed.\033[0m\n'