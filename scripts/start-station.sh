#!/usr/bin/env bash
# Manual start order for Ernie's CAT-stream station (TX-ready):
#   1) CAT-audio bridge (owns real USB serial)
#   2) LinBPQ
#   3) Optional ONE default packet modem via select-modem.sh
#
# NEVER starts WSJT-X / fldigi / JS8Call-improved / flrig here.
# Digi apps: scripts/tx-guard.sh start <app> (admin panel on demand).
# Prefer systemd units + set-autostart.sh for boot toggles.
# NOT TESTED on Ernie's Pi.
set -euo pipefail

LINBPQ_DIR="${LINBPQ_DIR:-$HOME/linbpq}"
LOG_DIR="${LOG_DIR:-$HOME/station-logs}"
STATE_DIR="${STATE_DIR:-$HOME/kg9ni5-station-state}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
START_DEFAULT_MODEM="${START_DEFAULT_MODEM:-1}"

mkdir -p "$LOG_DIR" "$STATE_DIR"

if [[ ! -x "$LINBPQ_DIR/linbpq" ]]; then
  echo "Missing executable $LINBPQ_DIR/linbpq — run scripts/install-linbpq.sh on the Pi."
  exit 1
fi
if [[ ! -f "$LINBPQ_DIR/bpq32.cfg" ]]; then
  echo "Missing $LINBPQ_DIR/bpq32.cfg — run scripts/apply-secrets.sh first."
  exit 1
fi
if grep -qE '__BPQ_WEB_(USER|PASSWORD)__|CHANGE_ME_PASSWORD' "$LINBPQ_DIR/bpq32.cfg"; then
  echo "Refusing to start: run scripts/apply-secrets.sh so web credentials come from secrets.env."
  exit 1
fi

if grep -Eiq '^[[:space:]]*TCPPORT=' "$LINBPQ_DIR/bpq32.cfg"; then
  echo "WARNING: TCPPORT found in bpq32.cfg — that opens a telnet-style listener."
fi
if grep -Eiq 'AXIP|DRIVER=[[:space:]]*AXIP' "$LINBPQ_DIR/bpq32.cfg"; then
  echo "WARNING: AXIP appears in bpq32.cfg — Ernie asked for no AX.IP."
fi
if grep -Eiq 'LINCHAT|APPLICATION[[:space:]].*CHAT' "$LINBPQ_DIR/bpq32.cfg"; then
  echo "WARNING: CHAT appears enabled in bpq32.cfg — Ernie asked for no chat server."
fi

PIDS=()
cleanup() {
  echo "Stopping foreground helpers (LinBPQ if still child) ..."
  for pid in "${PIDS[@]:-}"; do
    kill "$pid" 2>/dev/null || true
  done
}
trap cleanup EXIT INT TERM

if [[ -z "${CAT_BRIDGE_CMD:-}" ]]; then
  echo "CAT_BRIDGE_CMD is not set."
  echo "Set it to your nG-capable bridge command, or use systemd kg9ni5-cat-bridge.service."
  echo "See docs/cat-bridge-eval.md and docs/research-notes.md §4."
  exit 1
fi

echo "Starting CAT-audio bridge ..."
# shellcheck disable=SC2086
eval "$CAT_BRIDGE_CMD" >>"$LOG_DIR/cat-bridge.log" 2>&1 &
PIDS+=($!)
sleep 2
if ! kill -0 "${PIDS[0]}" 2>/dev/null; then
  echo "CAT-audio bridge exited early — check $LOG_DIR/cat-bridge.log"
  exit 1
fi

default="$(cat "$STATE_DIR/default-modem" 2>/dev/null || echo none)"
if [[ "$START_DEFAULT_MODEM" == "1" && "$default" != "none" && -n "$default" ]]; then
  echo "Starting default packet modem: $default"
  "$SCRIPT_DIR/select-modem.sh" "$default"
else
  echo "Packet modem not auto-started (default=$default). Use select-modem.sh when ready."
fi

echo "Starting LinBPQ (mail/BBS via LINMAIL). Digi GUIs stay off until tx-guard/admin."
cd "$LINBPQ_DIR"
# Replace shell with LinBPQ so trap cleanup does not kill it unexpectedly when using systemd;
# for interactive use, LinBPQ is the foreground process.
trap - EXIT
./linbpq
