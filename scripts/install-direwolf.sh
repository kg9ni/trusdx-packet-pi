#!/usr/bin/env bash
# Build/install Direwolf from source (common stock path on Raspberry Pi OS).
# Run ON the Raspberry Pi. NOT TESTED on Ernie's exact OS image.
set -euo pipefail

echo "Installing build dependencies (needs network once, or pre-cached packages) ..."
sudo apt-get update
# libhamlib-dev: so Direwolf can use PTT RIG … against the CAT-audio bridge / rigctld
sudo apt-get install -y git gcc make cmake libasound2-dev libudev-dev libhamlib-dev

BUILD_PARENT="${1:-$HOME/src}"
mkdir -p "$BUILD_PARENT"
cd "$BUILD_PARENT"

if [[ ! -d direwolf ]]; then
  git clone https://github.com/wb2osz/direwolf.git
fi
cd direwolf

# Use latest release tag if present; otherwise current default branch.
if git describe --tags --abbrev=0 >/dev/null 2>&1; then
  tag="$(git describe --tags --abbrev=0)"
  echo "Checking out latest tag: $tag"
  git checkout "$tag"
fi

rm -rf build
mkdir build
cd build
cmake ..
make -j"$(nproc)"
sudo make install

# Convenience: RPi udev / menu helpers when the upstream target exists
if make -C .. help 2>/dev/null | grep -q install-rpi; then
  sudo make -C .. install-rpi || true
fi

echo
echo "Direwolf installed. Check with: direwolf -h"
echo "Copy config/direwolf.conf.example to ~/direwolf.conf and fill OPEN items."
echo "Discover audio cards with: aplay -l && arecord -l"
