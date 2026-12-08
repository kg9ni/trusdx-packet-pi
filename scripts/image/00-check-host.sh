#!/usr/bin/env bash
# Feasibility check before building the ready-to-flash Pi image.
# Safe to run without sudo; reports what is missing.
#
# Ubuntu 26.04 (resolute): package qemu-user-static is VIRTUAL —
# install qemu-user-binfmt (pulls qemu-user). Binary is qemu-aarch64
# (not always qemu-aarch64-static).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ok=1

echo "=== KG9NI-5 image host check ==="
echo "package: $ROOT"
if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  echo "host: ${PRETTY_NAME:-unknown}"
fi
echo

need_cmd() {
  if command -v "$1" >/dev/null 2>&1; then
    echo "OK  command: $1"
  else
    echo "MISSING command: $1"
    ok=0
  fi
}

need_cmd wget
need_cmd xz
need_cmd losetup
need_cmd qemu-img
need_cmd parted
need_cmd sfdisk || true

# QEMU user-mode for aarch64 chroot (resolute vs older naming)
qemu_ok=0
if command -v qemu-aarch64-static >/dev/null 2>&1 || [[ -x /usr/bin/qemu-aarch64-static ]]; then
  echo "OK  qemu-aarch64-static"
  qemu_ok=1
fi
if command -v qemu-aarch64 >/dev/null 2>&1 || [[ -x /usr/bin/qemu-aarch64 ]]; then
  echo "OK  qemu-aarch64 (Ubuntu qemu-user)"
  qemu_ok=1
fi
if [[ -r /proc/sys/fs/binfmt_misc/qemu-aarch64 ]]; then
  echo "OK  binfmt qemu-aarch64 registered"
  qemu_ok=1
elif [[ -r /usr/lib/binfmt.d/qemu-aarch64.conf ]] || [[ -r /usr/share/qemu/binfmt.d/qemu-aarch64.conf ]]; then
  echo "NOTE  binfmt conf present but not yet registered in /proc (install/enable qemu-user-binfmt; reboot or restart systemd-binfmt if needed)"
fi

if [[ "$qemu_ok" -eq 0 ]]; then
  echo "MISSING aarch64 QEMU user emulator"
  echo "  On Ubuntu 26.04/resolute (and similar):"
  echo "    sudo apt-get install -y qemu-user-binfmt kpartx"
  echo "  (qemu-user-static is a virtual package → provided by qemu-user-binfmt)"
  echo "  Older Ubuntu/Debian may still use: sudo apt-get install -y qemu-user-static binfmt-support kpartx"
  ok=0
fi

if command -v kpartx >/dev/null 2>&1; then
  echo "OK  kpartx"
else
  echo "MISSING package kpartx (helps map image partitions)"
  ok=0
fi

avail_kb=$(df -Pk "$ROOT" | awk 'NR==2{print $4}')
avail_gb=$((avail_kb / 1024 / 1024))
echo "Disk free on package filesystem: ~${avail_gb} GiB (want ≥20 GiB free for work + .img.xz)"
if [[ "$avail_gb" -lt 20 ]]; then
  echo "LOW DISK — free more space before building"
  ok=0
fi

if [[ -f "$ROOT/config/secrets.env" ]]; then
  # shellcheck source=../lib/load-secrets.sh
  source "$ROOT/scripts/lib/load-secrets.sh"
  # Subshell: verify load without polluting this check's environment with secrets
  if (
    set -euo pipefail
    load_secrets "$ROOT/config/secrets.env"
    [[ -n "${BPQ_WEB_PASSWORD:-}" && -n "${HOTSPOT_SSID:-}" && -n "${HOTSPOT_PASSWORD:-}" && -n "${HOME_WIFI_PASSWORD:-}" ]]
  ); then
    echo "OK  config/secrets.env present and loads cleanly (values not shown; git-ignored)"
  else
    echo "BAD  config/secrets.env present but failed to load or missing required keys"
    echo "     Quote every value, e.g. HOTSPOT_SSID=\"Ernie iPhone 17\""
    ok=0
  fi
else
  echo "MISSING config/secrets.env — copy from secrets.env.example and fill passwords"
  ok=0
fi

if sudo -n true 2>/dev/null; then
  echo "OK  passwordless sudo available"
else
  echo "BLOCKED  sudo needs a password / TTY — image mount/chroot cannot run unattended"
  ok=0
fi

echo
if [[ "$ok" -eq 1 ]]; then
  echo "RESULT: host looks ready — run scripts/image/build-image.sh"
  exit 0
else
  echo "RESULT: not ready — fix MISSING/BLOCKED items (see docs/image-build.md)"
  exit 1
fi
