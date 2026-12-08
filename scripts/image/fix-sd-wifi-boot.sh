#!/usr/bin/env bash
# Fix a flashed shareable SD card from the OptiPlex (no re-flash).
#
# Diagnosed from the built image dist/station-pi3b-lite-20261208T160237Z:
#   1) cmdline still has init=.../firstboot — can stall before NetworkManager
#   2) no Wi-Fi country (US) — rfkill/regulatory can block association
#   3) userconfig.service still enabled (expects Imager wizard)
#   4) autoconnect-retries not set to forever (image predated that fix)
#
# Usage (Ernie — card in USB reader on OptiPlex):
#   cd ~/projects/station-5-rpi-linbpq-station
#   sudo bash scripts/image/fix-sd-wifi-boot.sh
#   # or: sudo bash scripts/image/fix-sd-wifi-boot.sh /dev/sdX
#
# Then eject the card, boot the Pi, wait ~2 minutes, check router for station-5.
set -euo pipefail

COUNTRY="${WIFI_COUNTRY:-US}"
ROOT_MNT="${ROOT_MNT:-/mnt/station-sd-root}"
BOOT_MNT="${BOOT_MNT:-/mnt/station-sd-boot}"

need_sudo() {
  if [[ "$(id -u)" -ne 0 ]]; then
    echo "Run with sudo: sudo bash $0 ${*:-}"
    exit 1
  fi
}

detect_disk() {
  local disk="${1:-}"
  if [[ -n "$disk" ]]; then
    echo "$disk"
    return
  fi
  echo "Looking for a removable SD/USB disk (not the OptiPlex system disk) ..." >&2
  # Prefer disks with a vfat boot labeled bootfs / a raspberry-like layout
  local cand
  for cand in /dev/sd[a-z] /dev/mmcblk[0-9]; do
    [[ -b "$cand" ]] || continue
    # Skip root disk
    if findmnt -n -o SOURCE / 2>/dev/null | grep -q "^${cand}"; then
      continue
    fi
    local p1="${cand}1"
    [[ "$cand" == /dev/mmcblk* ]] && p1="${cand}p1"
    if [[ -b "$p1" ]] && lsblk -n -o FSTYPE,LABEL "$p1" 2>/dev/null | grep -qiE 'vfat|fat|bootfs'; then
      echo "$cand"
      return
    fi
  done
  echo "ERROR: could not auto-detect SD card. Plug it in, then run:" >&2
  echo "  lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL" >&2
  echo "  sudo bash $0 /dev/sdX     # the whole disk, not a partition" >&2
  exit 1
}

part_name() {
  local disk="$1" num="$2"
  if [[ "$disk" == *mmcblk* || "$disk" == *nvme* ]]; then
    echo "${disk}p${num}"
  else
    echo "${disk}${num}"
  fi
}

need_sudo "$@"
DISK="$(detect_disk "${1:-}")"
BOOT_PART="$(part_name "$DISK" 1)"
ROOT_PART="$(part_name "$DISK" 2)"

echo "Using disk: $DISK"
echo "  boot: $BOOT_PART"
echo "  root: $ROOT_PART"
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT "$DISK"
echo
read -r -p "Type YES to patch this disk: " ans
[[ "$ans" == "YES" ]] || { echo "Aborted."; exit 1; }

mkdir -p "$BOOT_MNT" "$ROOT_MNT"
cleanup() {
  set +e
  umount "$BOOT_MNT" 2>/dev/null
  umount "$ROOT_MNT" 2>/dev/null
}
trap cleanup EXIT

mount "$BOOT_PART" "$BOOT_MNT"
mount "$ROOT_PART" "$ROOT_MNT"

# Boot firmware may be /boot or /boot/firmware on the card's rootfs view;
# the FAT partition itself IS the firmware partition when mounted directly.
FW="$BOOT_MNT"
if [[ -f "$BOOT_MNT/firmware/cmdline.txt" ]]; then
  FW="$BOOT_MNT/firmware"
fi

echo "=== 1) cmdline.txt: remove firstboot init= (let systemd start normally) ==="
CMDLINE="$FW/cmdline.txt"
if [[ ! -f "$CMDLINE" ]]; then
  echo "ERROR: $CMDLINE missing"
  exit 1
fi
cp -a "$CMDLINE" "$CMDLINE.bak-station"
# Drop firstboot init override; ensure quiet removed so ACT/serial show more if needed
sed -i \
  -e 's| init=/usr/lib/raspberrypi-sys-mods/firstboot||g' \
  -e 's| init=[^ ]*firstboot||g' \
  "$CMDLINE"
# Regulatory domain hint for cfg80211 (one line file)
if ! grep -q 'ieee80211_regdom' "$CMDLINE"; then
  line="$(tr -d '\n' <"$CMDLINE" | sed 's/[[:space:]]*$//')"
  echo "${line} cfg80211.ieee80211_regdom=${COUNTRY}" >"$CMDLINE"
fi
echo "cmdline now:"
cat "$CMDLINE"
# Ensure SSH flag
touch "$FW/ssh"

echo
echo "=== 2) Wi-Fi country=$COUNTRY + forever autoconnect ==="
mkdir -p "$ROOT_MNT/etc/wpa_supplicant"
cat >"$ROOT_MNT/etc/wpa_supplicant/wpa_supplicant.conf" <<EOF
# Written by fix-sd-wifi-boot.sh — country required for Pi Wi-Fi rfkill/regulatory
country=${COUNTRY}
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1
EOF
chmod 600 "$ROOT_MNT/etc/wpa_supplicant/wpa_supplicant.conf"

mkdir -p "$ROOT_MNT/etc/NetworkManager/conf.d"
cat >"$ROOT_MNT/etc/NetworkManager/conf.d/90-station-wifi-country.conf" <<EOF
[device]
wifi.country=${COUNTRY}
EOF
cat >"$ROOT_MNT/etc/NetworkManager/conf.d/90-station-wifi-retries.conf" <<'EOF'
[main]
autoconnect-retries-default=0
EOF

# Patch existing NM profiles if present
CONN_DIR="$ROOT_MNT/etc/NetworkManager/system-connections"
if [[ -d "$CONN_DIR" ]]; then
  shopt -s nullglob
  for f in "$CONN_DIR"/*.nmconnection; do
    echo "Updating $(basename "$f") ..."
    # Ensure autoconnect forever + priority kept
    if grep -q '^autoconnect-retries=' "$f"; then
      sed -i 's/^autoconnect-retries=.*/autoconnect-retries=0/' "$f"
    else
      sed -i '/^\[connection\]/a autoconnect-retries=0' "$f"
    fi
    if ! grep -q '^autoconnect=true' "$f" && ! grep -q '^autoconnect=yes' "$f"; then
      sed -i '/^\[connection\]/a autoconnect=true' "$f"
    fi
    # Explicit country on wifi section (harmless if unsupported)
    if grep -q '^\[wifi\]' "$f" && ! grep -q '^country=' "$f"; then
      sed -i "/^\[wifi\]/a country=${COUNTRY}" "$f"
    fi
    chmod 600 "$f"
  done
  shopt -u nullglob
  ls -la "$CONN_DIR"
else
  echo "WARNING: no NetworkManager system-connections dir on card"
fi

# Also mirror country for crda if package expects it
mkdir -p "$ROOT_MNT/etc/default"
echo "REGDOMAIN=${COUNTRY}" >"$ROOT_MNT/etc/default/crda"

echo
echo "=== 3) Disable Imager userconfig wizard; keep station login ==="
mkdir -p "$ROOT_MNT/etc/systemd/system"
# Mask/disable userconfig so it does not sit on tty8
if [[ -L "$ROOT_MNT/etc/systemd/system/multi-user.target.wants/userconfig.service" ]] || \
   [[ -e "$ROOT_MNT/etc/systemd/system/multi-user.target.wants/userconfig.service" ]]; then
  rm -f "$ROOT_MNT/etc/systemd/system/multi-user.target.wants/userconfig.service"
  echo "Removed userconfig.service from multi-user wants"
fi
ln -sf /dev/null "$ROOT_MNT/etc/systemd/system/userconfig.service"
# Ensure getty on tty1
mkdir -p "$ROOT_MNT/etc/systemd/system/getty.target.wants"
ln -sf /lib/systemd/system/getty@.service \
  "$ROOT_MNT/etc/systemd/system/getty.target.wants/getty@tty1.service" 2>/dev/null || true

# machine-id empty in image — give systemd a real one (or leave empty for first boot generate)
if [[ ! -s "$ROOT_MNT/etc/machine-id" ]]; then
  uuidgen | tr -d '-' >"$ROOT_MNT/etc/machine-id" || \
    head -c 16 /dev/urandom | xxd -p >"$ROOT_MNT/etc/machine-id"
  echo "Wrote /etc/machine-id"
fi

# Hostname reminder
echo station-5 >"$ROOT_MNT/etc/hostname"

echo
echo "=== 4) Quick sanity ==="
echo -n "hostname: "; cat "$ROOT_MNT/etc/hostname"
echo -n "station user: "; grep '^station:' "$ROOT_MNT/etc/passwd" || echo MISSING
echo -n "NM hotspot ssid: "; grep '^ssid=' "$CONN_DIR/ernie-iphone-hotspot.nmconnection" 2>/dev/null || echo missing
echo -n "NM home ssid: "; grep '^ssid=' "$CONN_DIR/home-netgear84.nmconnection" 2>/dev/null || echo missing
echo "wpa country file:"; cat "$ROOT_MNT/etc/wpa_supplicant/wpa_supplicant.conf"

sync
cleanup
trap - EXIT
echo
echo "DONE. Safely eject the SD card, put it in the Pi, power on."
echo "Wait 2–3 minutes. On the OptiPlex or phone, look for host station-5 / station-5.local"
echo "or a new DHCP lease on home wifi. Then:"
echo "  ssh station@station-5.local"
echo "  password: station"
echo
echo "If still dark: plug HDMI once and see if it is waiting on a console message;"
echo "or re-run this script after confirming the disk with lsblk."
