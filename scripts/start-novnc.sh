#!/usr/bin/env bash
# Start (or reuse) Xvfb + x11vnc + noVNC/websockify for digi GUIs on a phone.
# On-demand only — never enable at boot. NOT TESTED on Ernie's Pi 3B+.
set -euo pipefail

STATE_DIR="${STATE_DIR:-$HOME/kg9ni5-station-state}"
LOG_DIR="${LOG_DIR:-$HOME/station-logs}"
DISPLAY_NUM="${DIGI_DISPLAY:-:99}"
VNC_PORT="${VNC_PORT:-5900}"
NOVNC_PORT="${NOVNC_PORT:-6080}"
NOVNC_WEB="${NOVNC_WEB:-/usr/share/novnc}"

mkdir -p "$STATE_DIR" "$LOG_DIR"
export DISPLAY="$DISPLAY_NUM"

if ! xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
  command -v Xvfb >/dev/null || { echo "Xvfb not installed — run scripts/install-digi-apps.sh"; exit 1; }
  echo "Starting Xvfb $DISPLAY ..."
  Xvfb "$DISPLAY" -screen 0 1280x720x24 >>"$LOG_DIR/xvfb.log" 2>&1 &
  echo $! >"$STATE_DIR/xvfb.pid"
  sleep 1
fi

if ! pgrep -f "x11vnc.*$VNC_PORT" >/dev/null 2>&1; then
  command -v x11vnc >/dev/null || { echo "x11vnc not installed"; exit 1; }
  echo "Starting x11vnc on $VNC_PORT ..."
  # Localhost-ish field use: no password file by default — bind often via hotspot LAN.
  # OPEN: add -rfbauth if Ernie wants VNC password separate from admin Basic auth.
  x11vnc -display "$DISPLAY" -rfbport "$VNC_PORT" -forever -shared -localhost \
    >>"$LOG_DIR/x11vnc.log" 2>&1 &
  echo $! >"$STATE_DIR/x11vnc.pid"
  sleep 1
fi

if ! pgrep -f "websockify.*$NOVNC_PORT" >/dev/null 2>&1; then
  if command -v websockify >/dev/null 2>&1; then
    WEBARGS=()
    [[ -d "$NOVNC_WEB" ]] && WEBARGS=(--web "$NOVNC_WEB")
    echo "Starting websockify/noVNC on $NOVNC_PORT ..."
    # Listen on all interfaces for phone on hotspot; pair with admin auth + field network.
    websockify "${WEBARGS[@]}" "0.0.0.0:$NOVNC_PORT" "127.0.0.1:$VNC_PORT" \
      >>"$LOG_DIR/novnc.log" 2>&1 &
    echo $! >"$STATE_DIR/novnc.pid"
  else
    echo "websockify/novnc not installed — GUI is on Xvfb but phone needs noVNC."
    echo "Install: sudo apt-get install -y novnc websockify"
    exit 1
  fi
fi

echo "noVNC ready — open http://<pi-ip>:$NOVNC_PORT/vnc.html (from hotspot)"
echo "novnc_url=http://127.0.0.1:$NOVNC_PORT/vnc.html"
