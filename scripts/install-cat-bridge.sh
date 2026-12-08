#!/usr/bin/env bash
# Install W5PL-truSDX-Driver non-interactively (ALSA for systemd).
# Station uses default W5PL tx-rate (no --tx-rate 4808); see docs/cat-bridge-eval.md.
# Prefers ALSA loopback so systemd station-cat-bridge can run headless.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="${W5PL_DEST:-$HOME/modems/w5pl-trusdx}"
REPO="${W5PL_REPO:-https://github.com/jwheeler188/W5PL-truSDX-Driver.git}"

mkdir -p "$(dirname "$DEST")"
if [[ ! -d "$DEST/.git" ]]; then
  git clone --depth 1 "$REPO" "$DEST"
else
  git -C "$DEST" pull --ff-only || true
fi

[[ -f "$DEST/trusdx-txrx.py" ]] || { echo "Missing $DEST/trusdx-txrx.py"; exit 1; }
[[ -f "$DEST/linux/trusdx.sh" ]] || { echo "Missing $DEST/linux/trusdx.sh"; exit 1; }

echo "Installing packages (python serial/audio + pactl + ALSA loopback support) ..."
sudo apt-get update -qq
sudo apt-get install -y \
  python3 python3-pyaudio python3-serial python3-venv \
  pulseaudio-utils \
  portaudio19-dev \
  || true

# Python modules (distro packages or private venv like upstream install.sh)
if ! python3 -c "import pyaudio, serial" 2>/dev/null; then
  echo "Building private venv for pyaudio/pyserial ..."
  sudo apt-get install -y python3-dev portaudio19-dev gcc || true
  rm -rf "$DEST/linux/.venv"
  python3 -m venv "$DEST/linux/.venv"
  "$DEST/linux/.venv/bin/python" -m pip install -q --upgrade pip
  "$DEST/linux/.venv/bin/python" -m pip install -q pyaudio pyserial
fi

# Serial group
if ! id -nG | tr ' ' '\n' | grep -qx dialout; then
  sudo usermod -aG dialout "$USER" || true
  echo "NOTE: added to dialout — re-login/reboot once if serial still denied."
fi

# ModemManager ignore CH340 (tr)uSDX
UDEV_RULE=/etc/udev/rules.d/77-trusdx-modemmanager-ignore.rules
if [[ ! -f "$UDEV_RULE" ]]; then
  echo 'SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="7523", ENV{ID_MM_DEVICE_IGNORE}="1", ENV{ID_MM_PORT_IGNORE}="1"' \
    | sudo tee "$UDEV_RULE" >/dev/null
  sudo udevadm control --reload-rules 2>/dev/null || true
fi

# ALSA loopback (reliable under systemd; Pulse user session often missing)
echo "Configuring ALSA snd-aloop for headless bridge ..."
sudo modprobe snd-aloop id=Loopback 2>/dev/null || true
echo "snd-aloop" | sudo tee /etc/modules-load.d/trusdx-snd-aloop.conf >/dev/null
echo "options snd-aloop id=Loopback" | sudo tee /etc/modprobe.d/trusdx-snd-aloop.conf >/dev/null
ASRC="$HOME/.asoundrc"
touch "$ASRC"
sed -i '/^# >>> W5PL truSDX driver >>>/,/^# <<< W5PL truSDX driver <<</d' "$ASRC" 2>/dev/null || true
cat >>"$ASRC" <<'ALSA'
# >>> W5PL truSDX driver >>> (added by install-cat-bridge.sh)
pcm.trusdx_rx { type plug; slave.pcm "hw:Loopback,1,0"; hint { show on; description "truSDX receive audio" } }
pcm.trusdx_tx { type plug; slave.pcm "hw:Loopback,0,1"; hint { show on; description "truSDX transmit audio" } }
pcm.trusdx_drv_rx { type plug; slave.pcm "hw:Loopback,0,0"; hint { show on; description "truSDX driver RX" } }
pcm.trusdx_drv_tx { type plug; slave.pcm "hw:Loopback,1,1"; hint { show on; description "truSDX driver TX" } }
# <<< W5PL truSDX driver <<<
ALSA

chmod +x "$DEST/linux/trusdx.sh" "$DEST/linux/uninstall.sh" 2>/dev/null || true

mkdir -p "$ROOT/config"
cp -f "$ROOT/config/cat-bridge.env.example" "$ROOT/config/cat-bridge.env"
# Force absolute-ish HOME expansion in a file systemd can also partially use:
# start-cat-bridge.sh sources with bash so ${HOME} expands.
echo "Wrote $ROOT/config/cat-bridge.env (ALSA mode)"

echo
echo "Start: bash $ROOT/scripts/start-cat-bridge.sh"
echo "Or: sudo systemctl restart station-cat-bridge"
echo "Expect: /tmp/trusdx  and ALSA trusdx_tx / trusdx_rx"
echo "Point QtSoundModem ADEVICE at those ALSA names (or Pulse TRUSDX if not using --alsa)."
