#!/usr/bin/env bash
# Install local-only BPQMail.cfg / linmail.cfg seeds into ~/linbpq (no forwarding).
# Seeds use templates/placeholders — prefer generate-station-config.py.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST_DIR="${1:-$HOME/linbpq}"
mkdir -p "$DEST_DIR"

install_seed() {
  local seed="$1" dest="$2"
  if [[ -f "$dest" ]]; then
    echo "NOTE: $dest exists — not overwriting."
    return 0
  fi
  cp "$seed" "$dest"
  echo "Wrote $dest (local BBS only; no forward partners)."
}

install_seed "$ROOT/config/BPQMail.cfg.seed" "$DEST_DIR/BPQMail.cfg"
install_seed "$ROOT/config/linmail.cfg.example" "$DEST_DIR/linmail.cfg"
echo "Restart LinBPQ after apply-secrets if needed."
