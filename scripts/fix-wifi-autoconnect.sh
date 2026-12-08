#!/usr/bin/env bash
# Live fix: make saved Wi-Fi profiles keep retrying forever (no re-flash needed).
#
# Use when the Pi already boots and you can reach it somehow (home Wi-Fi,
# Ethernet, or after the hotspot finally connected). Safe to re-run.
#
# Why: image profiles originally used NetworkManager's default retries (4),
# which can pause ~5 minutes after failures. We set autoconnect-retries=0
# (forever) and keep iPhone hotspot priority above home Wi-Fi.
set -euo pipefail

if ! command -v nmcli >/dev/null 2>&1; then
  echo "nmcli not found — this Pi image uses NetworkManager."
  exit 1
fi

echo "Writing global NetworkManager retry default (forever) ..."
sudo mkdir -p /etc/NetworkManager/conf.d
sudo tee /etc/NetworkManager/conf.d/90-station-wifi-retries.conf >/dev/null <<'EOF'
# Keep trying Wi-Fi forever when APs are missing at boot (e.g. iPhone hotspot later).
[main]
autoconnect-retries-default=0
EOF

fix_one() {
  local name="$1" pri="$2"
  if ! nmcli -t -f NAME connection show | grep -Fxq "$name"; then
    echo "NOTE: connection '$name' not found — skip"
    return 0
  fi
  echo "Updating '$name' (autoconnect=yes, retries=forever, priority=$pri) ..."
  sudo nmcli connection modify "$name" \
    connection.autoconnect yes \
    connection.autoconnect-retries 0 \
    connection.autoconnect-priority "$pri"
}

# Names match scripts/image/chroot-setup.sh write_wifi ids
fix_one "ernie-iphone-hotspot" 100
fix_one "home-netgear84" 50

echo "Reloading NetworkManager ..."
sudo systemctl reload NetworkManager 2>/dev/null || sudo systemctl restart NetworkManager

echo
echo "Done."
echo "Plain language for Ernie:"
echo "  • If the iPhone hotspot was off when the Pi booted, the Pi keeps trying"
echo "    and should join when you turn the hotspot on — no power-cycle."
echo "  • If the Pi is already on home Wi-Fi (home wifi), it stays there until"
echo "    that link drops; it will not jump to the hotspot just because it appears."
echo "Check: nmcli -f NAME,AUTOCONNECT,AUTOCONNECT-PRIORITY connection show"
