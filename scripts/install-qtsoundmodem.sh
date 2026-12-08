#!/usr/bin/env bash
# Download G8BPQ piQtSoundModem64 (consume upstream; do not copy OptiPlex x86-64).
# NOT TESTED on Ernie's Pi 3B+.
set -euo pipefail

DEST="${QTSOUNDMODEM_DIR:-$HOME/modems/qtsoundmodem}"
URL="${QTSOUNDMODEM_URL:-https://www.cantab.net/users/john.wiseman/Downloads/Beta/piQtSoundModem64}"

mkdir -p "$DEST"
echo "Fetching $URL ..."
curl -fsSL -o "$DEST/piQtSoundModem64" "$URL"
chmod +x "$DEST/piQtSoundModem64"

echo "Install Qt5 runtime deps if needed (Pi):"
echo "  sudo apt-get install -y libqt5serialport5 libqt5multimedia5 libqt5widgets5 libfftw3f3"
echo
echo "Create $DEST/QtSoundModem.ini with:"
echo "  ModemType1=0          # AFSK AX.25 300bd (matches OptiPlex HF)"
echo "  [KISS] Port=8001 Server=1   # match LinBPQ Port 1"
echo "  audio + PTT aimed at CAT-audio bridge virtual devices (OPEN until bridge chosen)"
echo
echo "Run headless: cd $DEST && ./piQtSoundModem64 nogui"
echo "Or: scripts/select-modem.sh qtsoundmodem"
echo "Docs: docs/qtsoundmodem-qttermtcp.md"
