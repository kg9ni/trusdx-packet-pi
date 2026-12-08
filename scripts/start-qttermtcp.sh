#!/usr/bin/env bash
# Start QtTermTCP on the Pi under Xvfb (view with noVNC from iPhone).
# On-demand only — never enable at boot.
# Host mode → LinBPQ FBBPORT 8011 (no classic telnet). Does NOT take radio TX lock.
# NOT TESTED on Ernie's Pi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_DIR="${STATE_DIR:-$HOME/kg9ni5-station-state}"
LOG_DIR="${LOG_DIR:-$HOME/station-logs}"
DIR="${QTTERMTCP_DIR:-$HOME/modems/qttermtcp}"
BIN="${QTTERMTCP_BIN:-$DIR/piQtTermTCP64}"
DISPLAY_NUM="${DIGI_DISPLAY:-:99}"

mkdir -p "$STATE_DIR" "$LOG_DIR"

mode="$(cat "$STATE_DIR/operating-mode" 2>/dev/null || echo packet)"
if [[ "$mode" == digi:* ]]; then
  echo "ERROR: QtTermTCP is part of the packet suite — station is in $mode."
  echo "Switch first: scripts/station-mode.sh packet"
  exit 1
fi

if [[ ! -x "$BIN" ]]; then
  echo "Missing $BIN — run scripts/install-qttermtcp.sh"
  exit 1
fi

# Ensure display + noVNC for phone
"$ROOT/scripts/start-novnc.sh" || true
export DISPLAY="$DISPLAY_NUM"

# Seed a minimal ini for Host → 127.0.0.1:8011 if none exists (no passwords written here)
INI="$DIR/QtTermTCP.ini"
if [[ ! -f "$INI" ]]; then
  cat >"$INI" <<'EOF'
[General]
MYCALL=KG9NI
HostParams0=127.0.0.1|8011|kg9ni|||\r|KG9NI-6 Node
AutoConnect=0 0 0 0 0 0 0 0 0 0
KISSEnable=0
AGWEnable=0
VARAEnable=0
EOF
  echo "Wrote starter $INI — set password in QtTermTCP Setup Hosts (same as web login)."
fi

if [[ -f "$STATE_DIR/qttermtcp.pid" ]] && kill -0 "$(cat "$STATE_DIR/qttermtcp.pid")" 2>/dev/null; then
  echo "QtTermTCP already running (pid $(cat "$STATE_DIR/qttermtcp.pid"))."
  exit 0
fi

(
  cd "$DIR"
  "$BIN" >>"$LOG_DIR/qttermtcp.log" 2>&1 &
  echo $! >"$STATE_DIR/qttermtcp.pid"
)
sleep 1
if kill -0 "$(cat "$STATE_DIR/qttermtcp.pid")" 2>/dev/null; then
  echo "OK: QtTermTCP on DISPLAY=$DISPLAY — open noVNC, then Connect to 127.0.0.1:8011"
else
  echo "ERROR: QtTermTCP exited — see $LOG_DIR/qttermtcp.log"
  exit 1
fi
