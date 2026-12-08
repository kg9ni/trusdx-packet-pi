#!/usr/bin/env bash
# Run ON the Pi (HDMI/keyboard or SSH) after escaping the first-run wizard.
# Does NOT create a new user — station already exists.
#
#   sudo bash ~/station-5-rpi-linbpq-station/scripts/fix-pi-console-boot.sh
#
# Note: the first flashed image may not include this file yet — use the
# copy-paste block in docs/ernie-next-steps.md / coordinator message instead.
set -euo pipefail
COUNTRY="${WIFI_COUNTRY:-US}"

echo "=== Wi-Fi country $COUNTRY ==="
raspi-config nonint do_wifi_country "$COUNTRY" || true
mkdir -p /etc/wpa_supplicant /etc/NetworkManager/conf.d /etc/default
cat >/etc/wpa_supplicant/wpa_supplicant.conf <<EOF
country=${COUNTRY}
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1
EOF
chmod 600 /etc/wpa_supplicant/wpa_supplicant.conf
cat >/etc/NetworkManager/conf.d/90-station-wifi-country.conf <<EOF
[device]
wifi.country=${COUNTRY}
EOF
cat >/etc/NetworkManager/conf.d/90-station-wifi-retries.conf <<'EOF'
[main]
autoconnect-retries-default=0
EOF
echo "REGDOMAIN=${COUNTRY}" >/etc/default/crda

echo "=== rfkill unblock ==="
rfkill unblock all || true
rfkill unblock wifi || true

echo "=== NM profiles: autoconnect forever ==="
for f in /etc/NetworkManager/system-connections/*.nmconnection; do
  [[ -f "$f" ]] || continue
  if grep -q '^autoconnect-retries=' "$f"; then
    sed -i 's/^autoconnect-retries=.*/autoconnect-retries=0/' "$f"
  else
    sed -i '/^\[connection\]/a autoconnect-retries=0' "$f"
  fi
  if grep -q '^\[wifi\]' "$f" && ! grep -q '^country=' "$f"; then
    sed -i "/^\[wifi\]/a country=${COUNTRY}" "$f"
  fi
  chmod 600 "$f"
done

echo "=== Disable userconfig wizard ==="
systemctl disable userconfig.service 2>/dev/null || true
systemctl mask userconfig.service 2>/dev/null || true
systemctl stop userconfig.service 2>/dev/null || true
systemctl enable getty@tty1.service 2>/dev/null || true

echo "=== Strip firstboot from cmdline if present ==="
for cmd in /boot/firmware/cmdline.txt /boot/cmdline.txt; do
  [[ -f "$cmd" ]] || continue
  sed -i -e 's| init=/usr/lib/raspberrypi-sys-mods/firstboot||g' "$cmd"
  if ! grep -q 'ieee80211_regdom' "$cmd"; then
    line="$(tr -d '\n' <"$cmd" | sed 's/[[:space:]]*$//')"
    echo "${line} cfg80211.ieee80211_regdom=${COUNTRY}" >"$cmd"
  fi
  echo "Updated $cmd"
  cat "$cmd"
done
touch /boot/firmware/ssh 2>/dev/null || touch /boot/ssh 2>/dev/null || true

echo "=== Reload NetworkManager / try Wi-Fi ==="
systemctl restart NetworkManager || true
sleep 3
nmcli radio wifi on || true
nmcli connection reload || true
nmcli connection up home-netgear84 2>/dev/null || true
nmcli connection up ernie-iphone-hotspot 2>/dev/null || true

echo
echo "=== Status ==="
rfkill list || true
nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status || true
nmcli -f NAME,UUID,TYPE,AUTOCONNECT,AUTOCONNECT-PRIORITY connection show || true
echo
echo "IP addresses (use Ethernet for admin now):"
hostname -I || true
ip -br addr || true
echo
echo "Admin page: http://$(hostname -I | awk '{print $1}'):9090/"
echo "SSH: ssh station@$(hostname -I | awk '{print $1}')"
echo "Done. Reboot once if Wi-Fi still down: sudo reboot"
