#!/usr/bin/env bash
# Merge config/secrets.env into a working bpq32.cfg (web user/password only).
# Never prints secret values.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SECRETS="${SECRETS_FILE:-$ROOT/config/secrets.env}"
TEMPLATE="${BPQ_TEMPLATE:-$ROOT/config/bpq32.cfg}"
DEST="${1:-${BPQ_DEST:-$HOME/linbpq/bpq32.cfg}}"

if [[ ! -f "$SECRETS" ]]; then
  echo "Missing $SECRETS — copy config/secrets.env.example to config/secrets.env"
  exit 1
fi
# shellcheck source=lib/load-secrets.sh
source "$ROOT/scripts/lib/load-secrets.sh"
load_secrets "$SECRETS"

if [[ -z "${BPQ_WEB_PASSWORD:-}" || -z "${BPQ_WEB_USER:-}" ]]; then
  echo "BPQ_WEB_USER / BPQ_WEB_PASSWORD empty in secrets file."
  exit 1
fi

mkdir -p "$(dirname "$DEST")"
sed -e "s/__BPQ_WEB_USER__/${BPQ_WEB_USER//\//\\/}/g" \
    -e "s/__BPQ_WEB_PASSWORD__/${BPQ_WEB_PASSWORD//\//\\/}/g" \
    "$TEMPLATE" >"$DEST"

if grep -qE '__BPQ_WEB_(USER|PASSWORD)__' "$DEST"; then
  echo "ERROR: placeholder still present in $DEST"
  exit 1
fi
echo "Wrote $DEST (credentials from secrets; values not shown)."
