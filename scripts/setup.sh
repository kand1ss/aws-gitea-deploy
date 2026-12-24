
#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(git rev-parse --show-toplevel)"
ANSIBLE_DIR="$ROOT_DIR/ansible"
VENV_DIR="$ANSIBLE_DIR/.venv"

log() {
    printf '\n\033[1;34m==> %s\033[0m\n' "$1"
}

# Check Python
if ! command -v python3 >/dev/null 2>&1; then
    echo "python3 is required." >&2
    exit 1
fi

# Create virtual environment
if [[ ! -d "$VENV_DIR" ]]; then
    log "Creating Python virtual environment"
    python3 -m venv "$VENV_DIR"
fi

# Activate virtual environment
source "$VENV_DIR/bin/activate"

# Upgrade pip
log "Upgrading pip"
python -m pip install --upgrade pip

# Install dependencies
log "Installing Ansible dependencies"
python -m pip install -r "$ANSIBLE_DIR/requirements.txt"

# Install Ansible collections
if [[ -f "$ANSIBLE_DIR/requirements.yml" ]]; then
    log "Installing Ansible Collections"

    ansible-galaxy collection install \
        -r "$ANSIBLE_DIR/requirements.yml"
fi

log "Setup completed"

echo "Python environment: $VENV_DIR"
echo "Activate manually with:"
echo "source ansible/.venv/bin/activate"
