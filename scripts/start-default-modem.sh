#!/usr/bin/env bash
# Used by kg9ni5-default-modem.service at boot.
# Reads ~/kg9ni5-station-state/default-modem (direwolf|mercury|opennmsmodem|none).
# Refuses to start if a digi app holds TX.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_DIR="${STATE_DIR:-$HOME/kg9ni5-station-state}"
DEFAULT_MODEM_FILE="${STATE_DIR}/default-modem"
TX_GUARD="${ROOT}/scripts/tx-guard.sh"
SELECT="${ROOT}/scripts/select-modem.sh"

mkdir -p "$STATE_DIR"
# Ernie: all modems available via switch; boot default listener = QtSoundModem (AX.25 300).
if [[ ! -f "$DEFAULT_MODEM_FILE" ]]; then
  echo qtsoundmodem >"$DEFAULT_MODEM_FILE"
fi
mid="$(cat "$DEFAULT_MODEM_FILE" 2>/dev/null || echo qtsoundmodem)"
if [[ "$mid" == "none" || -z "$mid" ]]; then
  echo "default modem=none — nothing to start (other modems still selectable in admin)."
  exit 0
fi

# If digi somehow left running across reboot (shouldn't with no digi units), clear it.
if [[ -f "$STATE_DIR/active-digi" ]]; then
  echo "Clearing leftover digi state before boot modem ..."
  "$TX_GUARD" stop || true
fi

"$SELECT" "$mid"
# Boot path is always packet suite (digi never autostarts).
echo "packet" >"$STATE_DIR/operating-mode"
echo "modem:$mid" >"$STATE_DIR/tx-holder"
