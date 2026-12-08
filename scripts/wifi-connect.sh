#!/usr/bin/env bash
# Join hotspot or home Wi-Fi using credentials from secrets.env (values never printed).
# NOT TESTED on Ernie's Pi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SECRETS="${SECRETS_FILE:-$ROOT/config/secrets.env}"

usage() {
  cat <<'EOF'
Usage: wifi-connect.sh hotspot|home|status

  hotspot  — join HOTSPOT_SSID from secrets (Ernie iPhone 17)
  home     — join HOME_WIFI_SSID from secrets (NETGEAR84)
  status   — show Wi-Fi device state (no secrets)
EOF
}

if [[ ! -f "$SECRETS" ]]; then
  echo "Missing $SECRETS"
  exit 1
fi
# shellcheck source=lib/load-secrets.sh
source "$ROOT/scripts/lib/load-secrets.sh"
load_secrets "$SECRETS"

cmd="${1:-}"
case "$cmd" in
  ""|-h|--help) usage; exit 0 ;;
  status)
    nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev status 2>/dev/null || iwconfig 2>/dev/null || true
    ip -br addr show
    exit 0
    ;;
  hotspot)
    ssid="${HOTSPOT_SSID:-}"
    pass="${HOTSPOT_PASSWORD:-}"
    ;;
  home)
    ssid="${HOME_WIFI_SSID:-}"
    pass="${HOME_WIFI_PASSWORD:-}"
    ;;
  *) usage; exit 1 ;;
esac

if [[ -z "$ssid" || -z "$pass" ]]; then
  echo "SSID or password empty in secrets for '$cmd'."
  exit 1
fi

if ! command -v nmcli >/dev/null 2>&1; then
  echo "nmcli not found — install NetworkManager or join Wi-Fi another way."
  exit 1
fi

echo "Connecting to configured '$cmd' network (SSID not echoed if empty check passed) ..."
# nmcli will show SSID; password is passed securely via argument (visible in process list briefly — Pi local risk).
nmcli dev wifi connect "$ssid" password "$pass"
echo "Connected. Run scripts/show-ip.sh for the address."
