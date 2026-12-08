#!/usr/bin/env bash
# Build opennmsmodem from source WITH registered speeds enabled.
# Ernie: --registered --retries 20 (needs -DOPENNMSMODEM_REGISTERED=ON).
# Consume upstream only — no local patches. NOT TESTED on Ernie's Pi.
set -euo pipefail

SRC="${OPENNMSMODEM_SRC:-$HOME/src/opennmsmodem}"
PREFIX="${OPENNMSMODEM_PREFIX:-$HOME/modems/opennmsmodem}"
REPO="${OPENNMSMODEM_REPO:-https://gitlab.com/nmsgroup/opennmsmodem.git}"

mkdir -p "$(dirname "$SRC")" "$PREFIX"
if [[ ! -d "$SRC/.git" ]]; then
  git clone "$REPO" "$SRC"
else
  git -C "$SRC" fetch --tags || true
fi

cd "$SRC"
cmake -S . -B build \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DOPENNMSMODEM_REGISTERED=ON
cmake --build build -j"$(nproc 2>/dev/null || echo 1)"
cmake --install build || cp -a build/opennmsmodem "$PREFIX/" 2>/dev/null || \
  find build -name opennmsmodem -type f -executable -exec cp -a {} "$PREFIX/" \;

# MIT notice must ship with redistributed binaries (upstream file is LICENSE.md).
mkdir -p "$PREFIX"
if [[ -f "$SRC/LICENSE.md" ]]; then
  cp -f "$SRC/LICENSE.md" "$PREFIX/LICENSE.md"
elif [[ -f "$SRC/LICENSE" ]]; then
  cp -f "$SRC/LICENSE" "$PREFIX/LICENSE.md"
else
  echo "WARNING: upstream LICENSE.md missing after clone — see docs/THIRD_PARTY_LICENSES.md"
fi

echo "Binary under $PREFIX — set OPENNMSMODEM_BIN in config/modems/opennmsmodem.env"
echo "MIT licence copy: $PREFIX/LICENSE.md"
echo "Example args already include: --retries 20 --registered"
echo "Confirm: $PREFIX/opennmsmodem --help | grep -i registered"
