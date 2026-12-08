#!/usr/bin/env bash
# Allow station ports only from localhost + iPhone hotspot + home Wi-Fi.
#
# Open to hotspot/home (+ localhost):
#   8080  LinBPQ web (HTTPPORT) — WebMail, web Terminal, Edit Config
#   8011  FBBPORT — QtTermTCP Host mode
#   9090  station admin
#   6080  noVNC
#   22    SSH
#
# Classic telnet TCPPORT is NOT enabled in bpq32.cfg (not required for web UI).
# If you later uncomment TCPPORT=8010, this script allows it from 127.0.0.1 ONLY.
#
# See docs/linbpq-telnet-ports.md. NOT TESTED on Ernie's Pi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SECRETS="${SECRETS_FILE:-$ROOT/config/secrets.env}"

HOTSPOT_NET="${HOTSPOT_NET:-172.20.10.0/28}"
HOME_NET="${HOME_NET:-192.168.1.0/24}"
# Optional classic telnet — only if present in bpq32.cfg; never to LAN
LOCAL_TELNET_PORT="${LOCAL_TELNET_PORT:-8010}"

if [[ -f "$SECRETS" ]]; then
  # shellcheck source=lib/load-secrets.sh
  source "$ROOT/scripts/lib/load-secrets.sh"
  load_secrets "$SECRETS"
fi

if ! command -v ufw >/dev/null 2>&1; then
  echo "Installing ufw ..."
  sudo apt-get update
  sudo apt-get install -y ufw
fi

echo "Configuring ufw (default deny incoming) ..."
sudo ufw --force reset
sudo ufw default deny incoming
sudo ufw default allow outgoing

sudo ufw allow from "$HOME_NET" to any port 22 proto tcp comment 'SSH home'
sudo ufw allow from "$HOTSPOT_NET" to any port 22 proto tcp comment 'SSH hotspot'
sudo ufw allow from 127.0.0.1 to any port 22 proto tcp comment 'SSH local' || true

for port in 8080 8011 9090 6080; do
  sudo ufw allow from 127.0.0.1 to any port "$port" proto tcp comment "station local $port"
  sudo ufw allow from "$HOTSPOT_NET" to any port "$port" proto tcp comment "station hotspot $port"
  sudo ufw allow from "$HOME_NET" to any port "$port" proto tcp comment "station home $port"
done

# Classic telnet (TCPPORT): localhost only — never hotspot/home/WAN
sudo ufw allow from 127.0.0.1 to any port "$LOCAL_TELNET_PORT" proto tcp comment 'optional TCPPORT localhost only'
# Explicit: do NOT add HOTSPOT_NET/HOME_NET rules for LOCAL_TELNET_PORT

sudo ufw --force enable
sudo ufw status numbered

echo
echo "Hotspot net=$HOTSPOT_NET  Home net=$HOME_NET"
echo "LAN-open: 22,8080,8011,9090,6080. Localhost-only spare: $LOCAL_TELNET_PORT (TCPPORT if ever enabled)."
echo "Re-run with HOTSPOT_NET=… HOME_NET=… if subnets differ."
echo "Docs: docs/linbpq-telnet-ports.md"
