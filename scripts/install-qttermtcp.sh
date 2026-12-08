#!/usr/bin/env bash
# Download G8BPQ piQtTermTCP64 — on-demand on the Pi (Xvfb/noVNC), never at boot.
# Host mode uses LinBPQ FBBPORT 8011 (no TCPPORT). NOT TESTED on Ernie's Pi.
set -euo pipefail

DEST="${QTTERMTCP_DIR:-$HOME/modems/qttermtcp}"
URL="${QTTERMTCP_URL:-https://www.cantab.net/users/john.wiseman/Downloads/Beta/piQtTermTCP64}"

mkdir -p "$DEST"
echo "Fetching $URL ..."
curl -fsSL -o "$DEST/piQtTermTCP64" "$URL"
chmod +x "$DEST/piQtTermTCP64"

echo "Qt5 deps if needed:"
echo "  sudo apt-get install -y libqt5serialport5 libqt5multimedia5 libqt5widgets5"
echo
echo "Start: scripts/start-qttermtcp.sh  (or admin panel)"
echo "In QtTermTCP Setup Hosts: 127.0.0.1 port 8011, user/password = LinBPQ web login"
echo "View via noVNC from the iPhone (admin Open noVNC)."
