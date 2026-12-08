#!/usr/bin/env bash
# Start W5PL CAT-audio bridge (default tx-rate; --alsa under systemd).
# Prefer --alsa when started from systemd (no Pulse user session).
# First word of CAT_BRIDGE_CMD must be the script path (no env-var prefix).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="${LOG_DIR:-$HOME/station-logs}"
ENVF="${CAT_BRIDGE_ENV:-$ROOT/config/cat-bridge.env}"

mkdir -p "$LOG_DIR"

if [[ -f "$ENVF" ]]; then
  # shellcheck disable=SC1090
  set -a; source "$ENVF"; set +a
elif [[ -f "$ROOT/config/cat-bridge.env.example" ]]; then
  # shellcheck disable=SC1090
  set -a; source "$ROOT/config/cat-bridge.env.example"; set +a
  echo "NOTE: using cat-bridge.env.example — copy to cat-bridge.env after install."
fi

if [[ -z "${CAT_BRIDGE_CMD:-}" ]]; then
  echo "CAT_BRIDGE_CMD empty — run scripts/install-cat-bridge.sh first."
  exit 1
fi

# Resolve first token of the command for a clear "command not found" (exit 127)
# shellcheck disable=SC2086
set -- $CAT_BRIDGE_CMD
BRIDGE_BIN="${1:-}"
if [[ -z "$BRIDGE_BIN" || ! -e "$BRIDGE_BIN" ]]; then
  echo "ERROR: bridge script missing: ${BRIDGE_BIN:-"(empty)"}"
  echo "Clone/install W5PL: bash $ROOT/scripts/install-cat-bridge.sh"
  echo "Expected: \$HOME/modems/w5pl-trusdx/linux/trusdx.sh"
  exit 127
fi
if [[ ! -x "$BRIDGE_BIN" ]]; then
  chmod +x "$BRIDGE_BIN" || true
fi

echo "Starting CAT-audio bridge (see $LOG_DIR/cat-bridge.log)"
# shellcheck disable=SC2086
eval "$CAT_BRIDGE_CMD" >>"$LOG_DIR/cat-bridge.log" 2>&1
