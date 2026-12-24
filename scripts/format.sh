#!/usr/bin/env bash
# Usage:
#   format.sh         changed and untracked Terraform files
#   format.sh --all   everything under terraform/

set -Eeuo pipefail

die() { printf '%s\n' "$*" >&2; exit 1; }

cd "$(git rev-parse --show-toplevel)"
command -v terraform >/dev/null 2>&1 || die 'Missing dependency: terraform'

case "${1:-}" in
    --all)
        terraform fmt -recursive terraform/
        exit 0
        ;;
    '') ;;
    *) die "Unknown argument: $1" ;;
esac

TMP_LIST="$(mktemp)"
trap 'rm -f "$TMP_LIST"' EXIT

PATTERNS=('terraform/*.tf' 'terraform/*.tfvars' 'terraform/*.tftest.hcl')
git diff HEAD --name-only --no-renames --diff-filter=d -z -- "${PATTERNS[@]}" >"$TMP_LIST"
git ls-files --others --exclude-standard -z -- "${PATTERNS[@]}" >>"$TMP_LIST"

count=0
failed=0
while IFS= read -r -d '' file; do
    [[ -f "$file" ]] || continue
    count=$((count + 1))
    # Keep going so one syntax error does not hide the others.
    terraform fmt "$file" || failed=1
done <"$TMP_LIST"

(( count )) || echo 'No changed Terraform files.'
(( !failed )) || die 'Formatting failed for some files.'