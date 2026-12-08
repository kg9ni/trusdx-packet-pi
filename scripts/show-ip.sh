#!/usr/bin/env bash
# Print Wi-Fi / hotspot addresses so you can open LinBPQ on the iPhone.
# Safe to run any time on the Pi.
set -euo pipefail

hostname_fqdn="$(hostname)"
echo "Hostname:           ${hostname_fqdn}"
echo "Try in Safari:      http://${hostname_fqdn}.local:8080"
echo

echo "IPv4 addresses:"
if command -v hostname >/dev/null 2>&1; then
  hostname -I 2>/dev/null | tr ' ' '\n' | sed '/^$/d' | sed 's/^/  /' || true
fi

echo
echo "Wi-Fi details (if present):"
if command -v ip >/dev/null 2>&1; then
  ip -4 addr show wlan0 2>/dev/null || ip -4 addr show wlan1 2>/dev/null || \
    echo "  (no wlan0/wlan1 — is Wi-Fi up and joined to the hotspot?)"
fi

echo
echo "If .local does not work from the iPhone, type http://<one-of-the-IPv4s>:8080"
echo "Sysop sign-in uses the USER line in bpq32.cfg (unless LOCALNET matches)."
