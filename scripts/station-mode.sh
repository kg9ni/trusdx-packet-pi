#!/usr/bin/env bash
# Mutually exclusive operating modes for the Pi 3B+ (1 GB):
#   packet  = CAT bridge + LinBPQ + one packet modem (+ optional QtTermTCP)
#   digi:*  = exactly one of wsjtx|fldigi|js8call (+ optional flrig)
# Never run packet suite and a digi app together. Never two digi apps together.
# Boot autostart = packet suite only. NOT TESTED on Ernie's Pi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_DIR="${STATE_DIR:-$HOME/station-state}"
LOG_DIR="${LOG_DIR:-$HOME/station-logs}"
MODE_FILE="${STATE_DIR}/operating-mode"
HOLDER_FILE="${STATE_DIR}/tx-holder"
ACTIVE_DIGI="${STATE_DIR}/active-digi"
DEFAULT_MODEM_FILE="${STATE_DIR}/default-modem"
LOCK_FILE="${STATE_DIR}/mode.lock"
SELECT_MODEM="${ROOT}/scripts/select-modem.sh"
DISPLAY_NUM="${DIGI_DISPLAY:-:99}"
LINBPQ_DIR="${LINBPQ_DIR:-$HOME/linbpq}"

if [[ -f "$ROOT/config/digi.env" ]]; then
  # shellcheck disable=SC1091
  set -a; source "$ROOT/config/digi.env"; set +a
fi
if [[ -f "$ROOT/config/cat-bridge.env" ]]; then
  # shellcheck disable=SC1091
  set -a; source "$ROOT/config/cat-bridge.env"; set +a
fi

mkdir -p "$STATE_DIR" "$LOG_DIR"

usage() {
  cat <<'EOF'
Usage: station-mode.sh <command>

  status                         show operating mode + holders
  packet                         enter Packet suite (stops any digi first)
  digi <wsjtx|fldigi|js8call>    enter one digi mode (stops packet suite first)
                                 optional: WITH_FLRIG=1 (default) or WITH_FLRIG=0
  idle                           stop packet suite + digi (admin may stay up)
  assert-packet                  exit 0 only if mode is packet

Modes are mutually exclusive. Digi apps never autostart at boot.
EOF
}

mode_now() {
  cat "$MODE_FILE" 2>/dev/null || echo "unknown"
}

stop_pidfile() {
  local pf="$1"
  if [[ -f "$pf" ]]; then
    local pid
    pid="$(cat "$pf" 2>/dev/null || true)"
    if [[ -n "${pid:-}" ]] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
      for _ in $(seq 1 20); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.25
      done
      kill -9 "$pid" 2>/dev/null || true
    fi
    rm -f "$pf"
  fi
}

stop_qttermtcp() {
  stop_pidfile "$STATE_DIR/qttermtcp.pid"
  pkill -f '[p]iQtTermTCP' 2>/dev/null || true
  pkill -f '[Q]tTermTCP' 2>/dev/null || true
}

stop_digi_suite() {
  stop_pidfile "$STATE_DIR/wsjtx.pid"
  stop_pidfile "$STATE_DIR/fldigi.pid"
  stop_pidfile "$STATE_DIR/js8call.pid"
  stop_pidfile "$STATE_DIR/flrig.pid"
  pkill -f '[w]sjtx' 2>/dev/null || true
  pkill -f '[f]ldigi' 2>/dev/null || true
  pkill -f '[j]s8call' 2>/dev/null || true
  pkill -f '[f]lrig' 2>/dev/null || true
  rm -f "$ACTIVE_DIGI"
}

stop_linbpq() {
  if systemctl list-unit-files station-linbpq.service >/dev/null 2>&1; then
    sudo systemctl stop station-linbpq.service 2>/dev/null || true
  fi
  pkill -f '[.]/linbpq' 2>/dev/null || true
  pkill -f '[/]linbpq$' 2>/dev/null || true
}

stop_packet_suite() {
  echo "Stopping packet suite (QtTermTCP, modems, LinBPQ) ..."
  stop_qttermtcp
  "$SELECT_MODEM" stop 2>/dev/null || true
  stop_linbpq
}

ensure_bridge() {
  if systemctl list-unit-files station-cat-bridge.service >/dev/null 2>&1 \
     && systemctl is-active station-cat-bridge.service >/dev/null 2>&1; then
    echo "CAT bridge already active (systemd)."
    return 0
  fi
  if pgrep -f '[t]rusdx\.sh|[W]5PL|trusdx-txrx' >/dev/null 2>&1; then
    echo "CAT bridge process already running."
    return 0
  fi
  if systemctl list-unit-files station-cat-bridge.service >/dev/null 2>&1; then
    sudo systemctl start station-cat-bridge.service || true
    sleep 2
    return 0
  fi
  if [[ -n "${CAT_BRIDGE_CMD:-}" ]]; then
    echo "Starting CAT bridge in background ..."
    # shellcheck disable=SC2086
    eval "$CAT_BRIDGE_CMD" >>"$LOG_DIR/cat-bridge.log" 2>&1 &
    echo $! >"$STATE_DIR/cat-bridge.pid"
    sleep 2
  else
    echo "WARNING: CAT bridge not running and CAT_BRIDGE_CMD unset — radio path may be dead."
  fi
}

bounce_bridge_for_clean_ptt() {
  # Free PTT/audio ownership between modes when possible.
  echo "Recycling CAT bridge so the new mode owns audio/PTT cleanly ..."
  if systemctl list-unit-files station-cat-bridge.service >/dev/null 2>&1; then
    sudo systemctl restart station-cat-bridge.service || true
    sleep 2
    return 0
  fi
  stop_pidfile "$STATE_DIR/cat-bridge.pid"
  pkill -f '[t]rusdx\.sh' 2>/dev/null || true
  sleep 1
  ensure_bridge
}

start_linbpq() {
  if systemctl list-unit-files station-linbpq.service >/dev/null 2>&1; then
    sudo systemctl start station-linbpq.service || true
    sleep 1
    return 0
  fi
  if [[ -x "$LINBPQ_DIR/linbpq" ]]; then
    if ! pgrep -f '[l]inbpq' >/dev/null 2>&1; then
      (
        cd "$LINBPQ_DIR"
        ./linbpq >>"$LOG_DIR/linbpq.log" 2>&1 &
        echo $! >"$STATE_DIR/linbpq.pid"
      )
      sleep 1
    fi
  else
    echo "WARNING: LinBPQ binary not found at $LINBPQ_DIR/linbpq"
  fi
}

ensure_display() {
  export DISPLAY="${DISPLAY:-$DISPLAY_NUM}"
  if ! xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
    command -v Xvfb >/dev/null || { echo "Xvfb missing"; return 1; }
    Xvfb "$DISPLAY" -screen 0 1280x720x24 >>"$LOG_DIR/xvfb.log" 2>&1 &
    echo $! >"$STATE_DIR/xvfb.pid"
    sleep 1
  fi
}

start_one_digi() {
  local app="$1"
  local with_flrig="${2:-1}"
  local bin="" pidfile="" logfile=""

  case "$app" in
    wsjtx) bin="${WSJTX_BIN:-wsjtx}"; pidfile="$STATE_DIR/wsjtx.pid"; logfile="$LOG_DIR/wsjtx.log" ;;
    fldigi) bin="${FLDIGI_BIN:-fldigi}"; pidfile="$STATE_DIR/fldigi.pid"; logfile="$LOG_DIR/fldigi.log" ;;
    js8call) bin="${JS8CALL_BIN:-js8call}"; pidfile="$STATE_DIR/js8call.pid"; logfile="$LOG_DIR/js8call.log" ;;
    *) echo "Unknown digi app: $app"; return 1 ;;
  esac

  ensure_display
  "$ROOT/scripts/start-novnc.sh" || true

  if [[ "$with_flrig" == "1" ]]; then
    local fbin="${FLRIG_BIN:-flrig}"
    if command -v "$fbin" >/dev/null 2>&1 || [[ -x "$fbin" ]]; then
      "$fbin" >>"$LOG_DIR/flrig.log" 2>&1 &
      echo $! >"$STATE_DIR/flrig.pid"
      sleep 1
    else
      echo "NOTE: flrig not found — continuing without it."
    fi
  fi

  command -v "$bin" >/dev/null 2>&1 || [[ -x "$bin" ]] || {
    echo "$bin not found — install first (scripts/install-digi-apps.sh)."
    return 1
  }
  "$bin" >>"$logfile" 2>&1 &
  echo $! >"$pidfile"
  echo "$app" >"$ACTIVE_DIGI"
  sleep 1
  if kill -0 "$(cat "$pidfile")" 2>/dev/null; then
    echo "OK: digi mode $app (pid $(cat "$pidfile"))."
  else
    echo "ERROR: $app exited early — see $logfile"
    return 1
  fi
}

enter_packet() {
  echo "=== Entering PACKET suite mode ==="
  stop_digi_suite
  bounce_bridge_for_clean_ptt
  start_linbpq
  local mid
  mid="$(cat "$DEFAULT_MODEM_FILE" 2>/dev/null || echo qtsoundmodem)"
  if [[ "$mid" != "none" && -n "$mid" ]]; then
    "$SELECT_MODEM" "$mid" || echo "WARNING: default modem $mid failed to start"
    echo "modem:$mid" >"$HOLDER_FILE"
  else
    echo "none" >"$HOLDER_FILE"
  fi
  echo "packet" >"$MODE_FILE"
  echo "Mode=packet (LinBPQ + modem; QtTermTCP optional inside this mode only)."
}

enter_digi() {
  local app="$1"
  local with_flrig="${WITH_FLRIG:-1}"
  echo "=== Entering DIGI mode: $app (only program on radio) ==="
  stop_packet_suite
  stop_digi_suite
  bounce_bridge_for_clean_ptt
  start_one_digi "$app" "$with_flrig"
  echo "digi:$app" >"$MODE_FILE"
  echo "digi:$app" >"$HOLDER_FILE"
}

enter_idle() {
  echo "=== IDLE: stopping packet suite and digi ==="
  stop_digi_suite
  stop_packet_suite
  echo "idle" >"$MODE_FILE"
  echo "none" >"$HOLDER_FILE"
  echo "Radio apps stopped. Admin panel may still be running."
}

cmd="${1:-}"
case "$cmd" in
  ""|-h|--help) usage; exit 0 ;;
  status)
    echo "operating_mode=$(mode_now)"
    echo "tx_holder=$(cat "$HOLDER_FILE" 2>/dev/null || echo none)"
    echo "active_modem=$(cat "$STATE_DIR/active-modem" 2>/dev/null || echo none)"
    echo "active_digi=$(cat "$ACTIVE_DIGI" 2>/dev/null || echo none)"
    exit 0
    ;;
  assert-packet)
    [[ "$(mode_now)" == "packet" ]] || { echo "Not in packet mode ($(mode_now))"; exit 1; }
    exit 0
    ;;
esac

exec 9>"$LOCK_FILE"
flock -n 9 || { echo "ERROR: mode.lock busy — another mode switch in progress"; exit 1; }

case "$cmd" in
  packet) enter_packet ;;
  digi)
    app="${2:-}"
    case "$app" in
      wsjtx|fldigi|js8call) enter_digi "$app" ;;
      *) usage; exit 1 ;;
    esac
    ;;
  idle) enter_idle ;;
  *) usage; exit 1 ;;
esac
