#!/usr/bin/env bash
# Install stock ARM LinBPQ (pilinbpq) into a chosen directory.
# Run ON the Raspberry Pi (not required on the OptiPlex).
# NOT TESTED on Ernie's Pi image.
set -euo pipefail

DEST="${1:-$HOME/linbpq}"
BASE_URL="http://www.cantab.net/users/john.wiseman/Downloads/Beta"

echo "Install directory: $DEST"
echo "NOTE: pilinbpq is 32-bit ARM — on 64-bit Pi OS we install armhf multiarch libs."
mkdir -p "$DEST"
cd "$DEST"

# Without ld-linux-armhf.so.3, running linbpq fails with "No such file" / exit 127.
if [[ "$(uname -m)" == "aarch64" ]]; then
  echo "Ensuring armhf multiarch for 32-bit linbpq ..."
  sudo dpkg --add-architecture armhf || true
  sudo apt-get update -qq || true
  sudo apt-get install -y \
    libc6:armhf libstdc++6:armhf \
    libasound2:armhf zlib1g:armhf libpcap0.8:armhf libgcc-s1:armhf || {
    echo "WARNING: armhf libs install failed — linbpq may not start until fixed."
  }
fi

if [[ -f linbpq ]]; then
  ts="$(date -u +%Y%m%dT%H%M%SZ)"
  echo "Backing up existing linbpq -> linbpq.bak-$ts"
  cp -a linbpq "linbpq.bak-$ts"
fi

echo "Downloading pilinbpq ..."
wget -O pilinbpq "$BASE_URL/pilinbpq"
mv -f pilinbpq linbpq
chmod +x linbpq

echo "Setting network capabilities (recommended) ..."
if command -v setcap >/dev/null 2>&1; then
  sudo setcap "CAP_NET_ADMIN=ep CAP_NET_RAW=ep CAP_NET_BIND_SERVICE=ep" "$DEST/linbpq" || \
    echo "WARNING: setcap failed — you may need: sudo apt install libcap2-bin"
else
  echo "WARNING: setcap not found — install libcap2-bin if you need low ports / raw caps"
fi

echo "Downloading HTML management pages ..."
mkdir -p HTML
tmpzip="$(mktemp /tmp/HTMLPages.XXXXXX.zip)"
wget -O "$tmpzip" "$BASE_URL/HTMLPages.zip"
unzip -o "$tmpzip" -d HTML
rm -f "$tmpzip"

echo
echo "Done. Next:"
echo "  1. Copy this repo's config/bpq32.cfg into $DEST/bpq32.cfg"
echo "  2. Edit OPEN placeholders (password, LOCATOR, LOCALNET, radio timings)"
echo "  3. Install/start Direwolf, then run: $DEST/linbpq"
echo
echo "Remember: do not add TCPPORT, AXIP, or LINCHAT unless Ernie asks."
