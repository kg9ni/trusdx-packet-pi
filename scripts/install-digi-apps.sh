#!/usr/bin/env bash
# Install digi GUI stack for on-demand use (NEVER enable digi apps at boot).
# flrig, fldigi, WSJT-X, JS8Call-improved helpers + Xvfb/noVNC.
# NOT TESTED on Pi 3B+ 1 GB — may OOM; see docs/digi-apps-headless.md.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "Installing apt packages for headless digi apps (on-demand only) ..."
sudo apt-get update
sudo apt-get install -y \
  xvfb x11vnc novnc websockify \
  flrig fldigi \
  || true

echo
if apt-cache show wsjtx >/dev/null 2>&1; then
  echo "WSJT-X package available — installing ..."
  sudo apt-get install -y wsjtx || echo "wsjtx apt install failed — build from https://github.com/WSJTX/wsjtx"
else
  echo "WSJT-X: no apt package found. Build/install from https://github.com/WSJTX/wsjtx"
  echo "  then: export WSJTX_BIN=/path/to/wsjtx"
fi

echo
echo "JS8Call-improved: build/install from https://github.com/JS8Call-improved"
echo "  then: export JS8CALL_BIN=/path/to/js8call   (tx-guard defaults to 'js8call')"
echo
echo "Do NOT enable systemd WantedBy for these apps."
echo "Start only via admin panel http://<pi>:9090/ or:"
echo "  $ROOT/scripts/tx-guard.sh start <wsjtx|fldigi|js8call|flrig>"
echo "  $ROOT/scripts/start-novnc.sh"
echo
echo "Point digi apps at CAT-audio bridge virtual audio + flrig/virtual CAT once bridge is chosen (OPEN)."
