#!/usr/bin/env bash
# Enable/disable boot autostart for bridge / LinBPQ / default modem.
# Digi apps are never registered for boot.
# NOT TESTED on Ernie's Pi.
set -euo pipefail

STATE_DIR="${STATE_DIR:-$HOME/station-state}"
DEFAULT_MODEM_FILE="${STATE_DIR}/default-modem"
mkdir -p "$STATE_DIR"

usage() {
  cat <<'EOF'
Usage:
  set-autostart.sh bridge on|off
  set-autostart.sh rigctld on|off
  set-autostart.sh linbpq on|off
  set-autostart.sh modem <direwolf|qtsoundmodem|mercury|opennmsmodem|none>
  set-autostart.sh status

WSJT-X / fldigi / JS8Call-improved / QtTermTCP are never enabled at boot.
EOF
}

unit_for() {
  case "$1" in
    bridge)  echo station-cat-bridge.service ;;
    rigctld) echo station-rigctld.service ;;
    linbpq)  echo station-linbpq.service ;;
    modem)   echo station-default-modem.service ;;
    *) return 1 ;;
  esac
}

cmd="${1:-}"
case "$cmd" in
  ""|-h|--help) usage; exit 0 ;;
  status)
    for u in station-cat-bridge station-rigctld station-linbpq station-default-modem; do
      if systemctl list-unit-files "${u}.service" >/dev/null 2>&1; then
        en="$(systemctl is-enabled "${u}.service" 2>/dev/null || echo missing)"
        ac="$(systemctl is-active "${u}.service" 2>/dev/null || echo unknown)"
        echo "$u: enabled=$en active=$ac"
      else
        echo "$u: not installed"
      fi
    done
    echo "default-modem file: $(cat "$DEFAULT_MODEM_FILE" 2>/dev/null || echo none)"
    echo "digi apps / QtTermTCP: never autostart"
    exit 0
    ;;
  bridge|rigctld|linbpq)
    state="${2:-}"
    unit="$(unit_for "$cmd")"
    case "$state" in
      on)  sudo systemctl enable "$unit"; echo "enabled $unit" ;;
      off) sudo systemctl disable "$unit"; echo "disabled $unit" ;;
      *) usage; exit 1 ;;
    esac
    ;;
  modem)
    mid="${2:-}"
    case "$mid" in
      direwolf|qtsoundmodem|mercury|opennmsmodem)
        echo "$mid" >"$DEFAULT_MODEM_FILE"
        sudo systemctl enable station-default-modem.service
        echo "default modem=$mid; station-default-modem enabled"
        ;;
      none)
        echo none >"$DEFAULT_MODEM_FILE"
        sudo systemctl disable station-default-modem.service 2>/dev/null || true
        echo "default modem=none; station-default-modem disabled"
        ;;
      *) usage; exit 1 ;;
    esac
    ;;
  *) usage; exit 1 ;;
esac
