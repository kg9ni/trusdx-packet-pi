#!/usr/bin/env bash
# Install station-* systemd units (bridge, rigctld, linbpq, default modem, admin).
# Run on the Pi after the station package is in place. Does not start digi apps.
# NOT a shareable/generic installer — paths and User=station are for Ernie's station.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
USER_NAME="${SUDO_USER:-${USER:-station}}"
HOME_DIR="$(getent passwd "$USER_NAME" | cut -d: -f6 || echo "/home/$USER_NAME")"

units=(
  station-cat-bridge
  station-rigctld
  station-linbpq
  station-default-modem
  station-admin
)

echo "Installing packages for CAT PTT (hamlib rigctld) ..."
sudo apt-get update -qq || true
sudo apt-get install -y libhamlib-utils || {
  echo "WARNING: libhamlib-utils missing — install rigctld before enabling station-rigctld."
}

echo "Installing systemd units from $ROOT/systemd ..."
for u in "${units[@]}"; do
  src="$ROOT/systemd/${u}.service"
  [[ -f "$src" ]] || { echo "Missing $src"; exit 1; }
  tmp="$(mktemp)"
  sed -e "s|/home/station/shareable-station|$ROOT|g" \
      -e "s|User=station|User=$USER_NAME|g" \
      -e "s|/home/station/station-state|$HOME_DIR/station-state|g" \
      "$src" >"$tmp"
  sudo cp "$tmp" "/etc/systemd/system/${u}.service"
  rm -f "$tmp"
  echo "  installed ${u}.service"
done

sudo systemctl daemon-reload
echo
echo "Enable example (packet suite + CAT PTT):"
echo "  sudo systemctl enable --now station-cat-bridge station-rigctld station-linbpq station-default-modem"
echo "Order: cat-bridge → (sleep) rigctld → default modem / linbpq."
echo "Radio: (tr)uSDX VOX OFF; CAT keying via rigctld; W5PL default tx-rate (no --tx-rate 4808)."
