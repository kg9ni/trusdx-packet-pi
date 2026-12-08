#!/usr/bin/env bash
# Compatibility wrapper → scripts/station-mode.sh (mutually exclusive modes).
# Digi apps never at boot; never concurrent with packet suite or each other.
# NOT TESTED on Ernie's Pi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="${ROOT}/scripts/station-mode.sh"

usage() {
  cat <<'EOF'
Usage: tx-guard.sh <command> [args]

  status                 show operating mode / TX holder
  start <app>            enter digi mode (stops packet suite first)
                         apps: wsjtx | fldigi | js8call
                         WITH_FLRIG=0 to skip flrig (default starts flrig)
  stop                   leave digi → return to packet suite
  panic                  idle (stop packet suite + digi)
  assert-free            exit 0 if idle or no digi holder

Prefer: station-mode.sh packet | digi <app> | idle
EOF
}

cmd="${1:-}"
case "$cmd" in
  ""|-h|--help) usage; exit 0 ;;
  status) exec "$MODE" status ;;
  assert-free)
    out="$("$MODE" status)"
    echo "$out"
    if echo "$out" | grep -q '^operating_mode=digi:'; then
      exit 1
    fi
    exit 0
    ;;
  stop)
    # Leaving digi returns to the normal packet suite (boot mode).
    exec "$MODE" packet
    ;;
  panic)
    exec "$MODE" idle
    ;;
  start)
    app="${2:-}"
    case "$app" in
      wsjtx|fldigi|js8call)
        export WITH_FLRIG="${WITH_FLRIG:-1}"
        exec "$MODE" digi "$app"
        ;;
      flrig)
        echo "flrig-only is not a station mode. Use digi wsjtx|fldigi|js8call (flrig starts with them by default)."
        exit 1
        ;;
      *) usage; exit 1 ;;
    esac
    ;;
  *) usage; exit 1 ;;
esac
