#!/usr/bin/env bash
# Apply /boot/firmware/station.conf (or /boot/station.conf) once on the Pi.
# Shareable image only — not used by Ernie’s personal KG9NI package.
set -euo pipefail

ROOT="${STATION_ROOT:-/home/station/shareable-station}"
BOOT_CANDIDATES=(
  /boot/firmware/station.conf
  /boot/station.conf
  /boot/firmware/station.conf.txt
)
MARKER=/var/lib/shareable-station/firstboot-done
OUT=/var/lib/shareable-station/generated
LOG=/var/log/shareable-station-firstboot.log

mkdir -p "$(dirname "$MARKER")" "$OUT" "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
echo "=== firstboot $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="

if [[ -f "$MARKER" ]]; then
  echo "Already applied ($MARKER) — exit."
  exit 0
fi

CONF=""
for c in "${BOOT_CANDIDATES[@]}"; do
  if [[ -f "$c" ]]; then
    CONF="$c"
    break
  fi
done

if [[ -z "$CONF" ]]; then
  echo "No station.conf on boot partition yet."
  echo "Place station.conf (see config/station.conf.example) and reboot, or"
  echo "open http://<pi-ip>:9091/ after Ethernet/Wi-Fi is up."
  # Keep unit successful so boot continues; web helper can write the file later.
  exit 0
fi

python3 "$ROOT/scripts/generate-station-config.py" \
  --conf "$CONF" \
  --out-dir "$OUT" \
  --strict-passwords

# shellcheck disable=SC1091
source "$OUT/station-identity.env"

# Hostname
hostnamectl set-hostname "$HOSTNAME" || true
if grep -qE '^127\.0\.1\.1' /etc/hosts; then
  sed -i "s/^127\\.0\\.1\\.1.*/127.0.1.1\t$HOSTNAME/" /etc/hosts
else
  printf '127.0.1.1\t%s\n' "$HOSTNAME" >>/etc/hosts
fi

# Linux password for LINUX_USER (must already exist on image)
if id "$LINUX_USER" >/dev/null 2>&1; then
  echo "${LINUX_USER}:${LINUX_PASSWORD}" | chpasswd
else
  echo "WARNING: user $LINUX_USER missing — skip chpasswd"
fi

# Install LinBPQ / mail configs into that user's home
HOME_DIR="$(getent passwd "$LINUX_USER" | cut -d: -f6)"
mkdir -p "$HOME_DIR/linbpq"
cp -f "$OUT/bpq32.cfg" "$HOME_DIR/linbpq/bpq32.cfg"
cp -f "$OUT/linmail.cfg" "$HOME_DIR/linbpq/linmail.cfg"
cp -f "$OUT/BPQMail.cfg" "$HOME_DIR/linbpq/BPQMail.cfg"
install -m 600 -o "$LINUX_USER" -g "$LINUX_USER" "$OUT/secrets.env" \
  "$ROOT/config/secrets.env" 2>/dev/null || \
  install -m 600 "$OUT/secrets.env" "$ROOT/config/secrets.env"
chown -R "$LINUX_USER:$LINUX_USER" "$HOME_DIR/linbpq" || true

# Wi-Fi country + optional NM profiles
raspi-config nonint do_wifi_country "${WIFI_COUNTRY:-US}" 2>/dev/null || true
rfkill unblock wifi 2>/dev/null || true
if [[ -n "${WIFI_SSID:-}" && -n "${WIFI_PSK:-}" ]]; then
  nmcli connection delete "station-wifi-1" 2>/dev/null || true
  nmcli connection add type wifi ifname wlan0 con-name "station-wifi-1" \
    ssid "$WIFI_SSID" wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$WIFI_PSK" \
    connection.autoconnect yes connection.autoconnect-retries 0 \
    802-11-wireless.country "${WIFI_COUNTRY:-US}" || true
fi
if [[ -n "${WIFI_SSID_2:-}" && -n "${WIFI_PSK_2:-}" ]]; then
  nmcli connection delete "station-wifi-2" 2>/dev/null || true
  nmcli connection add type wifi ifname wlan0 con-name "station-wifi-2" \
    ssid "$WIFI_SSID_2" wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$WIFI_PSK_2" \
    connection.autoconnect yes connection.autoconnect-retries 0 \
    802-11-wireless.country "${WIFI_COUNTRY:-US}" || true
fi
systemctl restart NetworkManager 2>/dev/null || true

# Apply BPQ web password placeholders if helper exists
if [[ -x "$ROOT/scripts/apply-secrets.sh" ]]; then
  sudo -u "$LINUX_USER" bash "$ROOT/scripts/apply-secrets.sh" || true
fi

# Ensure packet units know about rigctld ordering; restart suite
systemctl daemon-reload || true
systemctl restart kg9ni5-cat-bridge.service 2>/dev/null || true
systemctl restart kg9ni5-rigctld.service 2>/dev/null || true
systemctl restart kg9ni5-linbpq.service 2>/dev/null || true
systemctl restart kg9ni5-default-modem.service 2>/dev/null || true

# Retire boot conf so secrets are not left on the FAT partition
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
mv -f "$CONF" "${CONF}.applied-$STAMP" || true
touch "$MARKER"
chmod 644 "$MARKER"
echo "First-boot apply complete for $BBS_CALL / $NODE_CALL"
