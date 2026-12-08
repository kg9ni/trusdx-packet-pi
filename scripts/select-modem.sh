#!/usr/bin/env bash
# Select exactly one radio modem for the KG9NI-5 station.
# Hard guard: flock on radio.lock + stop digi apps + stop all known modems before start.
# Modems: direwolf | qtsoundmodem | mercury | opennmsmodem
# Digi GUIs (WSJT-X/fldigi/JS8Call) / QtTermTCP are never started here — use tx-guard / admin.
# NOT TESTED on Ernie's Pi. Does not modify upstream modem projects.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_DIR="${STATE_DIR:-$HOME/kg9ni5-station-state}"
LOG_DIR="${LOG_DIR:-$HOME/station-logs}"
LOCK_FILE="${STATE_DIR}/radio.lock"
HOLDER_FILE="${STATE_DIR}/tx-holder"
ACTIVE_FILE="${STATE_DIR}/active-modem"
MODEMS_DIR="${ROOT}/config/modems"

mkdir -p "$STATE_DIR" "$LOG_DIR"

usage() {
  cat <<'EOF'
Usage: select-modem.sh <modem>|status|stop

  direwolf       AX.25 300 baud (Direwolf KISS :8001)
  qtsoundmodem   AX.25 300 baud (QtSoundModem / UZ7HO; prefer KISS :8001)
  mercury        Rhizomatica/mercury (VARA :8300); LinBPQ sends RETRIES=20
  opennmsmodem   nmsgroup/opennmsmodem (VARA :8300); --registered --retries 20
  stop           stop every modem
  status         show active modem

Only one modem may run. Shared CAT/PTT via the CAT-audio bridge (nG 0.256 stream).
EOF
}

port_busy() {
  local port="$1"
  if command -v ss >/dev/null 2>&1; then
    ss -ltn "sport = :$port" 2>/dev/null | grep -q ":$port"
  else
    return 1
  fi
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

stop_all_modems() {
  stop_pidfile "$STATE_DIR/direwolf.pid"
  stop_pidfile "$STATE_DIR/qtsoundmodem.pid"
  stop_pidfile "$STATE_DIR/opennmsmodem.pid"
  stop_pidfile "$STATE_DIR/mercury.pid"
  pkill -f '[d]irewolf .*-c' 2>/dev/null || true
  pkill -f '[p]iQtSoundModem' 2>/dev/null || true
  pkill -f '[Q]tSoundModem' 2>/dev/null || true
  pkill -f '[o]pennmsmodem' 2>/dev/null || true
  # mercury is a common name — only kill if we had a pidfile (already stopped above)
  rm -f "$ACTIVE_FILE"
  sleep 1
}

assert_ports_free_for() {
  local modem="$1"
  case "$modem" in
    direwolf|qtsoundmodem)
      if port_busy 8001; then
        echo "ERROR: TCP 8001 still in use after stop — refusing dual KISS owner."
        exit 1
      fi
      ;;
    mercury|opennmsmodem)
      if port_busy 8300 || port_busy 8100; then
        echo "ERROR: TCP 8300/8100 still in use after stop — refusing dual VARA/KISS owner."
        exit 1
      fi
      ;;
  esac
}

load_env() {
  local name="$1"
  local f="$MODEMS_DIR/${name}.env"
  local ex="$MODEMS_DIR/${name}.env.example"
  if [[ -f "$f" ]]; then
    # shellcheck disable=SC1090
    set -a; source "$f"; set +a
  elif [[ -f "$ex" ]]; then
    # shellcheck disable=SC1090
    set -a; source "$ex"; set +a
    echo "NOTE: using $ex — copy to ${name}.env and set real paths."
  else
    echo "Missing $ex"
    exit 1
  fi
}

start_direwolf() {
  load_env direwolf
  local bin="${DIREWOLF_BIN:-direwolf}"
  local conf="${DIREWOLF_CONF:-$HOME/direwolf.conf}"
  [[ -f "$conf" ]] || { echo "Missing $conf"; exit 1; }
  command -v "$bin" >/dev/null || [[ -x "$bin" ]] || { echo "direwolf not found"; exit 1; }
  "$bin" -c "$conf" -t 0 >>"$LOG_DIR/direwolf.log" 2>&1 &
  echo $! >"$STATE_DIR/direwolf.pid"
}

start_qtsoundmodem() {
  load_env qtsoundmodem
  local bin="${QTSOUNDMODEM_BIN:-}"
  local dir="${QTSOUNDMODEM_DIR:-$HOME/modems/qtsoundmodem}"
  [[ -n "$bin" && -x "$bin" ]] || {
    echo "Set QTSOUNDMODEM_BIN to piQtSoundModem64 (see scripts/install-qtsoundmodem.sh)."
    exit 1
  }
  [[ -d "$dir" ]] || { echo "Missing $dir (ini + binary workdir)"; exit 1; }
  (
    cd "$dir"
    # shellcheck disable=SC2086
    "$bin" ${QTSOUNDMODEM_ARGS:-nogui} >>"$LOG_DIR/qtsoundmodem.log" 2>&1 &
    echo $! >"$STATE_DIR/qtsoundmodem.pid"
  )
}

start_opennmsmodem() {
  load_env opennmsmodem
  local bin="${OPENNMSMODEM_BIN:-}"
  [[ -n "$bin" && -x "$bin" ]] || { echo "Set OPENNMSMODEM_BIN (build from https://gitlab.com/nmsgroup/opennmsmodem)."; exit 1; }
  # Docs: --retries N (1–255); --registered only if built with OPENNMSMODEM_REGISTERED=ON
  # shellcheck disable=SC2086
  "$bin" ${OPENNMSMODEM_ARGS:-} >>"$LOG_DIR/opennmsmodem.log" 2>&1 &
  echo $! >"$STATE_DIR/opennmsmodem.pid"
}

start_mercury() {
  load_env mercury
  local bin="${MERCURY_BIN:-mercury}"
  command -v "$bin" >/dev/null || [[ -x "$bin" ]] || { echo "mercury binary not found"; exit 1; }
  # shellcheck disable=SC2086
  "$bin" ${MERCURY_ARGS:-} >>"$LOG_DIR/mercury.log" 2>&1 &
  echo $! >"$STATE_DIR/mercury.pid"
  # RETRIES=20 is also in bpq32.cfg VARA CONFIG (LinBPQ sends it on attach/connect).
}

require_packet_mode_for_start() {
  local mode
  mode="$(cat "$STATE_DIR/operating-mode" 2>/dev/null || echo packet)"
  if [[ "$mode" == digi:* ]]; then
    echo "ERROR: station is in $mode — packet modems are off."
    echo "Switch to Packet suite first: scripts/station-mode.sh packet"
    exit 1
  fi
}

cmd="${1:-}"
case "$cmd" in
  ""|-h|--help) usage; exit 0 ;;
  status)
    echo "active: $(cat "$ACTIVE_FILE" 2>/dev/null || echo none)"
    echo "operating_mode: $(cat "$STATE_DIR/operating-mode" 2>/dev/null || echo unknown)"
    ls -l "$STATE_DIR"/*.pid 2>/dev/null || echo "(no pidfiles)"
    exit 0
    ;;
  stop)
    exec 9>"$LOCK_FILE"
    flock -n 9 || { echo "ERROR: radio.lock busy"; exit 1; }
    stop_all_modems
    if [[ -f "$HOLDER_FILE" ]] && grep -q '^modem:' "$HOLDER_FILE" 2>/dev/null; then
      echo "none" >"$HOLDER_FILE"
    fi
    echo "All modems stopped."
    exit 0
    ;;
  direwolf|qtsoundmodem|mercury|opennmsmodem) ;;
  *) usage; exit 1 ;;
esac

require_packet_mode_for_start

exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  echo "ERROR: another select-modem holds radio.lock — refusing dual TX path."
  exit 1
fi

echo "Stopping any running modems ..."
stop_all_modems
assert_ports_free_for "$cmd"

echo "Starting $cmd ..."
case "$cmd" in
  direwolf) start_direwolf ;;
  qtsoundmodem) start_qtsoundmodem ;;
  opennmsmodem) start_opennmsmodem ;;
  mercury) start_mercury ;;
esac

echo "$cmd" >"$ACTIVE_FILE"
echo "modem:$cmd" >"$HOLDER_FILE"
sleep 1
pf="$STATE_DIR/${cmd}.pid"
if [[ -f "$pf" ]] && kill -0 "$(cat "$pf")" 2>/dev/null; then
  echo "OK: $cmd running (pid $(cat "$pf")). TX holder=modem:$cmd"
else
  echo "ERROR: $cmd did not stay up — see $LOG_DIR/"
  rm -f "$ACTIVE_FILE"
  echo "none" >"$HOLDER_FILE"
  exit 1
fi
