#!/usr/bin/env bash
# Usage: setup.sh [--force]

set -Eeuo pipefail

ROOT_DIR="$(git rev-parse --show-toplevel)"
cd "$ROOT_DIR"

ANSIBLE_DIR="$ROOT_DIR/ansible"
VENV_DIR="$ANSIBLE_DIR/.venv"
COLLECTIONS_DIR="$ANSIBLE_DIR/.collections"
STAMP="$VENV_DIR/.setup-stamp"

PYTHON_MAJOR="$("python3" -c 'import sys; print(sys.version_info.major)')"
PYTHON_MINOR="$("python3" -c 'import sys; print(sys.version_info.minor)')"

if (( PYTHON_MAJOR < 3 || (PYTHON_MAJOR == 3 && PYTHON_MINOR < 14) )); then
    die "Python >= 3.14 is required. Found $SYSTEM_PY"
fi

FORCE=0
case "${1:-}" in
    '')      ;;
    --force) FORCE=1 ;;
    *)       echo "Unknown argument: $1" >&2; exit 2 ;;
esac

log() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }
die() { printf '%s\n' "$*" >&2; exit 1; }

# Fail early and report everything that is missing at once.
missing=()
for cmd in python3 terraform tflint sha256sum; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done
(( ${#missing[@]} == 0 )) || die "Missing dependencies: ${missing[*]}"
[[ -f "$ANSIBLE_DIR/requirements.txt" ]] || die 'ansible/requirements.txt not found.'

# Recreate a venv that is broken, half-created or built by another Python.
py_version() { "$1" -c 'import sys; print("%d.%d" % sys.version_info[:2])'; }
SYSTEM_PY="$(py_version python3)"

if [[ "$(py_version "$VENV_DIR/bin/python" 2>/dev/null || true)" != "$SYSTEM_PY" ]] ||
    ! "$VENV_DIR/bin/python" -m pip --version >/dev/null 2>&1 ||
    [[ ! -f "$VENV_DIR/bin/activate" ]]; then
    log "Creating virtual environment (Python $SYSTEM_PY)"
    python3 -m venv --clear "$VENV_DIR"
fi

# Everyone who activates the venv (lint.sh included) sees project collections.
if ! grep -q 'ANSIBLE_COLLECTIONS_PATH' "$VENV_DIR/bin/activate"; then
    printf '\nexport ANSIBLE_COLLECTIONS_PATH=%q\n' "$COLLECTIONS_DIR" \
        >>"$VENV_DIR/bin/activate"
fi
# shellcheck disable=SC1091
source "$VENV_DIR/bin/activate"

# Skip installation if no input has changed since the last successful run.
inputs=(ansible/requirements.txt)
for file in ansible/requirements.yml .tflint.hcl terraform/*/.tflint.hcl; do
    if [[ -f "$file" ]]; then inputs+=("$file"); fi
done
HASH="$({ echo "$SYSTEM_PY"; sha256sum "${inputs[@]}" "${BASH_SOURCE[0]}"; } | sha256sum)"

if (( !FORCE )) && [[ -f "$STAMP" && "$(<"$STAMP")" == "$HASH" ]] &&
    [[ ! -f ansible/requirements.yml || -d "$COLLECTIONS_DIR" ]]; then
    log 'Environment is up to date (use --force to reinstall)'
else
    rm -f "$STAMP"

    log 'Installing Python dependencies'
    python -m pip install --disable-pip-version-check -r ansible/requirements.txt

    if [[ -f ansible/requirements.yml ]]; then
        log 'Installing Ansible collections'
        args=(-r ansible/requirements.yml -p "$COLLECTIONS_DIR")
        if (( FORCE )); then args+=(--force); fi
        ansible-galaxy collection install "${args[@]}"
    fi

    for dir in terraform/bootstrap terraform/infrastructure; do
        if [[ -d "$dir" ]]; then
            log "Installing TFLint plugins: $dir"
            tflint \
                --chdir="$dir" \
                --config="$ROOT_DIR/.tflint.hcl" \
                --init
        fi
    done

    printf '%s\n' "$HASH" >"$STAMP"
fi

# Versioned hook. Never override an existing hook setup silently.
bash "$ROOT_DIR/scripts/install-hooks.sh"