#!/usr/bin/env bash
# Install/enable the thin Safari admin panel (does not start digi GUIs).
# NOT TESTED on Ernie's Pi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UNIT_SRC="$ROOT/systemd/kg9ni5-admin.service"
UNIT_DST="/etc/systemd/system/kg9ni5-admin.service"

if [[ ! -f "$ROOT/config/secrets.env" ]]; then
  echo "Copy config/secrets.env.example → config/secrets.env and set BPQ_WEB_USER/PASSWORD first."
  exit 1
fi

chmod +x "$ROOT/admin/server.py" "$ROOT/scripts/"*.sh

echo "Installing systemd unit (paths assume package at $ROOT and user kg9ni) ..."
# Rewrite WorkingDirectory/paths if package not under /home/kg9ni/...
tmp="$(mktemp)"
sed -e "s|/home/kg9ni/kg9ni-5-rpi-linbpq-station|$ROOT|g" \
    -e "s|User=kg9ni|User=${SUDO_USER:-${USER}}|g" \
    -e "s|/home/kg9ni/kg9ni5-station-state|/home/${SUDO_USER:-${USER}}/kg9ni5-station-state|g" \
    -e "s|SECRETS_FILE=/home/kg9ni/kg9ni-5-rpi-linbpq-station/config/secrets.env|SECRETS_FILE=$ROOT/config/secrets.env|g" \
    "$UNIT_SRC" >"$tmp"

sudo cp "$tmp" "$UNIT_DST"
rm -f "$tmp"
sudo systemctl daemon-reload
sudo systemctl enable --now kg9ni5-admin.service

echo
echo "Admin panel: http://<pi-ip>:9090/"
echo "Login = LinBPQ web user/password from secrets.env (BPQ_WEB_*)."
echo "LinBPQ mail/terminal/config: buttons open :8080 (start LinBPQ first)."
echo "Digi GUIs: on-demand from the panel after scripts/install-digi-apps.sh"
