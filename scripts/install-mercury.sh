#!/usr/bin/env bash
# Build/install Rhizomatica mercury from source (consume upstream; no fork edits).
# Prefer a build ≥1.9.23 so LinBPQ RETRIES=20 is accepted.
# NOT TESTED on Ernie's Pi 3B+.
set -euo pipefail

SRC="${MERCURY_SRC:-$HOME/src/mercury}"
PREFIX="${MERCURY_PREFIX:-$HOME/modems/mercury}"
REPO="${MERCURY_REPO:-https://github.com/Rhizomatica/mercury.git}"

mkdir -p "$(dirname "$SRC")" "$PREFIX"
if [[ ! -d "$SRC/.git" ]]; then
  git clone "$REPO" "$SRC"
else
  git -C "$SRC" fetch --tags || true
fi

echo "Building mercury in $SRC ..."
# Upstream build steps vary by release — follow README if this fails.
cd "$SRC"
if [[ -f CMakeLists.txt ]]; then
  cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX"
  cmake --build build -j"$(nproc 2>/dev/null || echo 1)"
  cmake --install build
elif [[ -f Makefile ]]; then
  make -j"$(nproc 2>/dev/null || echo 1)"
  make PREFIX="$PREFIX" install || cp -a mercury "$PREFIX/" 2>/dev/null || true
else
  echo "Unrecognized mercury build system — open upstream README and adjust this script."
  exit 1
fi

echo "Install under $PREFIX (set MERCURY_BIN in config/modems/mercury.env)."
echo "Remember: bpq32.cfg VARA CONFIG already has RETRIES=20."
