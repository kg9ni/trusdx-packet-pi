#!/usr/bin/env bash
# Headless helpers: unique hostname + Avahi (.local) reminders for iPhone hotspot.
# Run ON the Pi with sudo when you want the hostname changed.
# NOT TESTED against every iOS Personal Hotspot version.
set -euo pipefail

NEW_HOSTNAME="${1:-packet-pi}"

echo "This will set the Pi hostname to: $NEW_HOSTNAME"
echo "Safari target becomes: http://${NEW_HOSTNAME}.local:8080"
echo

if [[ "${EUID}" -ne 0 ]]; then
  echo "Re-run with sudo to apply the hostname, e.g.:"
  echo "  sudo $0 $NEW_HOSTNAME"
  echo
else
  hostnamectl set-hostname "$NEW_HOSTNAME"
  if grep -q '^10\.0\.0\.1\|^127\.0\.1\.1' /etc/hosts 2>/dev/null; then
    # Keep 127.0.1.1 mapping in sync on Debian/Raspberry Pi OS style hosts files
    if grep -q '127.0.1.1' /etc/hosts; then
      sed -i "s/^127.0.1.1.*/127.0.1.1\t${NEW_HOSTNAME}/" /etc/hosts
    fi
  fi
  echo "Hostname set."
fi

echo "Ensuring Avahi (mDNS / .local) is installed ..."
if ! dpkg -s avahi-daemon >/dev/null 2>&1; then
  apt-get update
  apt-get install -y avahi-daemon
fi
systemctl enable --now avahi-daemon 2>/dev/null || true

echo
echo "Next steps for you:"
echo "  1. Join this Pi to the iPhone Personal Hotspot Wi-Fi."
echo "  2. On the Pi run:  $(dirname "$0")/show-ip.sh"
echo "  3. On the iPhone Safari try:  http://${NEW_HOSTNAME}.local:8080"
echo "  4. If that fails, use the numeric IP from show-ip.sh"
echo
echo "OPEN: confirm the hotspot subnet and set LOCALNET in bpq32.cfg to match."
