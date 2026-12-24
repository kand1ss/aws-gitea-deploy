
#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(git rev-parse --show-toplevel)"
HOOKS_DIR="$(git -C "$ROOT_DIR" rev-parse --git-path hooks)"
HOOK_FILE="$HOOKS_DIR/pre-commit"

mkdir -p "$HOOKS_DIR"

if [[ -f "$HOOK_FILE" ]]; then
    echo "Existing pre-commit hook found."

    if ! grep -q 'scripts/lint.sh' "$HOOK_FILE"; then
        echo "Refusing to overwrite an existing hook."
        exit 1
    fi

    echo "Hook already installed."
    exit 0
fi

cat > "$HOOK_FILE" <<'EOF'
#!/usr/bin/env bash

set -Eeuo pipefail

ROOT_DIR="$(git rev-parse --show-toplevel)"

exec "$ROOT_DIR/scripts/lint.sh"
EOF

chmod +x "$HOOK_FILE"

echo "Pre-commit hook installed successfully."
