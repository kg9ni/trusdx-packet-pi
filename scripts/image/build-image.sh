#!/usr/bin/env bash
# Build a ready-to-flash 64-bit Raspberry Pi OS Lite image for Pi 3B+
# for the SHAREABLE station (placeholders + first-boot). No personal secrets.
#
# REQUIRES: sudo (password), qemu-user-binfmt, kpartx, ~20+ GiB free.
# Output: dist/shareable-pi3b-lite-*.img.xz + .sha256 (git-ignored).
# Do NOT upload/publish the image unless Ernie explicitly asks.
#
# Re-runnable: reuses dist/work/base-*.img(.xz); cleans stale mounts/loops first.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DIST="$ROOT/dist"
WORK="${IMAGE_WORK:-$DIST/work}"
# Official Lite 64-bit — pin may need updating when Raspberry Pi changes URLs
BASE_URL="${RPI_OS_URL:-https://downloads.raspberrypi.com/raspios_lite_arm64/images/raspios_lite_arm64-2024-11-19/2024-11-19-raspios-bookworm-arm64-lite.img.xz}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
RAW_NAME="shareable-pi3b-lite-${STAMP}.img"
XZ_NAME="${RAW_NAME}.xz"

LOOP=""
MNT=""
BOOT_MNT=""

cleanup() {
  set +e
  # Unmount deepest paths first
  if [[ -n "${MNT:-}" && -d "$MNT" ]]; then
    for p in \
      "$MNT/dev/pts" "$MNT/dev" "$MNT/proc" "$MNT/sys" "$MNT/run" \
      "$MNT/boot/firmware" "$MNT/boot" \
      "$MNT"
    do
      if mountpoint -q "$p" 2>/dev/null; then
        sudo umount -l "$p" 2>/dev/null || true
      fi
    done
  fi
  if [[ -n "${LOOP:-}" ]]; then
    # Drop partition maps if kpartx was used
    sudo kpartx -d "$LOOP" 2>/dev/null || true
    sudo losetup -d "$LOOP" 2>/dev/null || true
  fi
  # Detach any loop still bound to leftover custom imgs in WORK
  if [[ -d "$WORK" ]]; then
    local img dev
    for img in "$WORK"/shareable-pi3b-lite-*.img "$WORK"/station-pi3b-lite-*.img; do
      [[ -e "$img" ]] || continue
      while read -r dev; do
        [[ -n "$dev" ]] || continue
        sudo kpartx -d "$dev" 2>/dev/null || true
        sudo losetup -d "$dev" 2>/dev/null || true
      done < <(losetup -j "$img" 2>/dev/null | cut -d: -f1 || true)
    done
  fi
}

cleanup_stale_before_start() {
  echo "Cleaning any stale mounts/loops from a previous attempt ..."
  MNT="$WORK/mnt"
  LOOP=""
  cleanup
  # Leftover custom imgs (base img/xz kept for reuse)
  rm -f "$WORK"/station-pi3b-lite-*.img "$WORK"/shareable-pi3b-lite-*.img
  rm -rf "$WORK/station-src"
  # Orphan mount dir is fine to keep
  sudo mkdir -p "$WORK/mnt" 2>/dev/null || mkdir -p "$WORK/mnt"
}

echo "=== Shareable Pi station image build (no personal secrets) ==="
bash "$ROOT/scripts/image/00-check-host.sh" || {
  echo
  echo "Host check failed. On the OptiPlex, Ernie must:"
  echo "  1. Open a terminal and run a sudo command once so this session can use sudo, OR"
  echo "     temporarily allow passwordless sudo for your user."
  echo "  2. Ubuntu 26.04/resolute:"
  echo "       sudo apt-get install -y qemu-user-binfmt kpartx parted rsync xz-utils wget"
  echo "     (qemu-user-static is virtual → provided by qemu-user-binfmt)"
  echo "  3. Re-run: bash scripts/image/build-image.sh"
  echo "This shareable build does NOT require config/secrets.env."
  exit 1
}

mkdir -p "$DIST" "$WORK"
cd "$WORK"

BASE_XZ="$WORK/base-raspios-lite-arm64.img.xz"
BASE_IMG="$WORK/base-raspios-lite-arm64.img"
CUSTOM_IMG="$WORK/$RAW_NAME"
MNT="$WORK/mnt"

# Install EXIT trap early so failures during mount/chroot still clean up
trap cleanup EXIT

cleanup_stale_before_start

# --- download (reuse existing) ------------------------------------------------
if [[ -f "$BASE_IMG" ]]; then
  echo "Reusing existing base image: $BASE_IMG"
elif [[ -f "$BASE_XZ" ]]; then
  echo "Reusing downloaded archive: $BASE_XZ"
else
  echo "Downloading base image (large) ..."
  wget -c -O "$BASE_XZ.partial" "$BASE_URL"
  mv -f "$BASE_XZ.partial" "$BASE_XZ"
fi

# --- decompress --------------------------------------------------------------
# xz -dk of foo.img.xz writes foo.img — same path as BASE_IMG. Do NOT mv onto itself.
if [[ ! -f "$BASE_IMG" ]]; then
  if [[ ! -f "$BASE_XZ" ]]; then
    echo "ERROR: neither $BASE_IMG nor $BASE_XZ present"
    exit 1
  fi
  echo "Decompressing base image ..."
  # Stream to a temp name, then rename — avoids same-file mv and partial .img on Ctrl-C
  xz -dck "$BASE_XZ" >"$BASE_IMG.partial"
  mv -f "$BASE_IMG.partial" "$BASE_IMG"
fi
if [[ ! -s "$BASE_IMG" ]]; then
  echo "ERROR: base image missing or empty after decompress: $BASE_IMG"
  exit 1
fi
echo "Base image ready ($(du -h "$BASE_IMG" | awk '{print $1}'))"

# --- customize copy ----------------------------------------------------------
echo "Copying base → custom image (expandable) ..."
cp -f "$BASE_IMG" "$CUSTOM_IMG"
# Grow by ~4G for packages / builds
qemu-img resize -f raw "$CUSTOM_IMG" +4G

echo "Mapping partitions (needs sudo) ..."
LOOP="$(sudo losetup -f --show -P "$CUSTOM_IMG")"
echo "LOOP=$LOOP"
sleep 2

resolve_parts() {
  ROOTPART=""
  BOOTPART=""
  if [[ -e "${LOOP}p2" && -e "${LOOP}p1" ]]; then
    ROOTPART="${LOOP}p2"
    BOOTPART="${LOOP}p1"
    return 0
  fi
  # Some kernels need kpartx device-mapper nodes
  sudo kpartx -av "$LOOP" >/tmp/station-kpartx.out 2>&1 || sudo kpartx -av "$CUSTOM_IMG" >/tmp/station-kpartx.out 2>&1 || true
  sleep 1
  local base
  base="$(basename "$LOOP")"
  if [[ -e "/dev/mapper/${base}p2" ]]; then
    ROOTPART="/dev/mapper/${base}p2"
    BOOTPART="/dev/mapper/${base}p1"
    return 0
  fi
  # losetup -P sometimes uses /dev/loopNpN after partprobe
  sudo partprobe "$LOOP" 2>/dev/null || sudo losetup -c "$LOOP" 2>/dev/null || true
  sleep 1
  if [[ -e "${LOOP}p2" && -e "${LOOP}p1" ]]; then
    ROOTPART="${LOOP}p2"
    BOOTPART="${LOOP}p1"
    return 0
  fi
  return 1
}

if ! resolve_parts; then
  echo "ERROR: could not find partition devices for $LOOP"
  ls -l "${LOOP}"* 2>/dev/null || true
  cat /tmp/station-kpartx.out 2>/dev/null || true
  exit 1
fi
echo "BOOTPART=$BOOTPART ROOTPART=$ROOTPART"

# Grow partition 2 to fill image (best-effort)
sudo parted -s "$LOOP" resizepart 2 100% || true
sudo partprobe "$LOOP" 2>/dev/null || sudo losetup -c "$LOOP" 2>/dev/null || true
sleep 1
# Re-resolve in case nodes changed after resize
resolve_parts || true
sudo e2fsck -fy "$ROOTPART" || true
sudo resize2fs "$ROOTPART" || true

sudo mkdir -p "$MNT"
sudo mount "$ROOTPART" "$MNT"

# Bookworm+ often uses boot/firmware; older images use boot
BOOT_MNT=""
if [[ -d "$MNT/boot/firmware" ]]; then
  sudo mount "$BOOTPART" "$MNT/boot/firmware"
  BOOT_MNT="$MNT/boot/firmware"
elif [[ -d "$MNT/boot" ]]; then
  sudo mount "$BOOTPART" "$MNT/boot"
  BOOT_MNT="$MNT/boot"
else
  echo "WARNING: no /boot or /boot/firmware in image root — SSH flag may be skipped"
fi

# Bind mounts for chroot
sudo mount --bind /dev "$MNT/dev"
sudo mount --bind /dev/pts "$MNT/dev/pts"
sudo mount --bind /proc "$MNT/proc"
sudo mount --bind /sys "$MNT/sys"
sudo mount --bind /run "$MNT/run"

# qemu / binfmt for aarch64 chroot
install_qemu_into_chroot() {
  local src=""
  if [[ -x /usr/bin/qemu-aarch64-static ]]; then
    src=/usr/bin/qemu-aarch64-static
  elif [[ -x /usr/bin/qemu-aarch64 ]]; then
    src=/usr/bin/qemu-aarch64
  elif command -v qemu-aarch64-static >/dev/null 2>&1; then
    src="$(command -v qemu-aarch64-static)"
  elif command -v qemu-aarch64 >/dev/null 2>&1; then
    src="$(command -v qemu-aarch64)"
  fi

  if [[ -n "$src" ]]; then
    echo "Staging QEMU interpreter into chroot from $src"
    sudo mkdir -p "$MNT/usr/bin"
    sudo cp -f "$src" "$MNT/usr/bin/qemu-aarch64"
    sudo cp -f "$src" "$MNT/usr/bin/qemu-aarch64-static"
    sudo chmod 755 "$MNT/usr/bin/qemu-aarch64" "$MNT/usr/bin/qemu-aarch64-static"
  else
    echo "NOTE: no host qemu-aarch64(-static) file to copy into chroot"
  fi

  if [[ -r /proc/sys/fs/binfmt_misc/qemu-aarch64 ]]; then
    echo "OK  host binfmt qemu-aarch64 is registered"
  elif [[ -z "$src" ]]; then
    echo "ERROR: no qemu-aarch64 binary and no binfmt registration — cannot chroot aarch64"
    echo "Install: sudo apt-get install -y qemu-user-binfmt"
    exit 1
  else
    echo "WARNING: binfmt qemu-aarch64 not registered; relying on copied interpreter in chroot"
    echo "If chroot fails, run: sudo apt-get install -y qemu-user-binfmt && sudo systemctl restart systemd-binfmt"
  fi
}
install_qemu_into_chroot

# Smoke-test aarch64 chroot before the long setup
echo "Testing aarch64 chroot ..."
sudo chroot "$MNT" /bin/true
sudo chroot "$MNT" /bin/bash -c 'uname -m' | tee /tmp/station-chroot-uname.txt
grep -Eq 'aarch64|arm64' /tmp/station-chroot-uname.txt || {
  echo "ERROR: chroot uname is not aarch64 — binfmt/qemu not working"
  cat /tmp/station-chroot-uname.txt
  exit 1
}

# Stage station source — never bake personal secrets
STAGE="$WORK/station-src"
rm -rf "$STAGE"
rsync -a --delete \
  --exclude '.git' \
  --exclude 'dist' \
  --exclude 'station-logs' \
  --exclude 'config/secrets.env' \
  "$ROOT/" "$STAGE/"
rm -f "$STAGE/config/secrets.env"
sudo mkdir -p "$MNT/opt/shareable-station-src"
sudo rsync -a "$STAGE/" "$MNT/opt/shareable-station-src/"

# Enable SSH via boot flag; ship example station.conf on bootfs
if [[ -n "$BOOT_MNT" ]]; then
  sudo touch "$BOOT_MNT/ssh"
  sudo cp -f "$ROOT/config/station.conf.example" "$BOOT_MNT/station.conf.example"
fi

echo "Running chroot customization (long — packages + builds) ..."
sudo chroot "$MNT" /bin/bash -c '
  export STATION_SRC=/opt/shareable-station-src
  bash /opt/shareable-station-src/scripts/image/chroot-setup.sh
'

# Belt-and-suspenders on the host-mounted boot partition (same as chroot edits):
# remove stock firstboot init= so headless boots reach NetworkManager, and set
# Wi-Fi regulatory domain. (Flashed 20261208T160237Z image lacked this — see
# scripts/image/fix-sd-wifi-boot.sh for live SD repair without re-flash.)
if [[ -n "$BOOT_MNT" && -f "$BOOT_MNT/cmdline.txt" ]]; then
  echo "Sanitizing $BOOT_MNT/cmdline.txt (strip firstboot, add regdom=US) ..."
  sudo sed -i -e 's| init=/usr/lib/raspberrypi-sys-mods/firstboot||g' "$BOOT_MNT/cmdline.txt"
  if ! grep -q 'ieee80211_regdom' "$BOOT_MNT/cmdline.txt"; then
    line="$(sudo tr -d '\n' <"$BOOT_MNT/cmdline.txt")"
    echo "${line} cfg80211.ieee80211_regdom=US" | sudo tee "$BOOT_MNT/cmdline.txt" >/dev/null
  fi
  sudo touch "$BOOT_MNT/ssh"
  echo "cmdline: $(sudo cat "$BOOT_MNT/cmdline.txt")"
fi

# Ensure no secrets file was staged
sudo rm -f "$MNT/opt/shareable-station-src/config/secrets.env" \
  "$MNT/home/station/shareable-station/config/secrets.env" || true

# Explicit cleanup before shrink/compress (trap also runs on EXIT)
cleanup
trap - EXIT
LOOP=""
MNT=""

# --- shrink to near-minimum (first boot still expands via resize2fs_once) -----
echo "Shrinking root filesystem and image to reduce download/card size ..."
LOOP="$(sudo losetup -f --show -P "$CUSTOM_IMG")"
trap cleanup EXIT
resolve_parts || {
  echo "ERROR: cannot resolve partitions for shrink"
  exit 1
}
sudo e2fsck -fy "$ROOTPART"
# Minimize ext4 (blocks); leave a little slack via -M then +32M if possible
sudo resize2fs -M "$ROOTPART"
# Read new filesystem block count / size
BLOCK_SIZE="$(sudo tune2fs -l "$ROOTPART" | awk -F: '/Block size/{gsub(/ /,"",$2); print $2}')"
BLOCK_COUNT="$(sudo tune2fs -l "$ROOTPART" | awk -F: '/Block count/{gsub(/ /,"",$2); print $2}')"
FS_BYTES=$((BLOCK_SIZE * BLOCK_COUNT))
# Partition 2 starts at sector 1056768 on stock Lite; keep start, shrink end.
PART2_START=1056768
# Add ~64 MiB slack after FS for safety, align to 1 MiB
SLACK=$((64 * 1024 * 1024))
ALIGN=$((1024 * 1024))
PART2_BYTES=$(( (FS_BYTES + SLACK + ALIGN - 1) / ALIGN * ALIGN ))
PART2_SECTORS=$((PART2_BYTES / 512))
PART2_END=$((PART2_START + PART2_SECTORS - 1))
echo "FS_BYTES=$FS_BYTES PART2_END_sector=$PART2_END"
sudo parted -s "$LOOP" unit s resizepart 2 "${PART2_END}s"
sudo partprobe "$LOOP" 2>/dev/null || sudo losetup -c "$LOOP" 2>/dev/null || true
sleep 1
resolve_parts || true
sudo e2fsck -fy "$ROOTPART" || true
# Truncate whole image to end of partition 2 (+ 1 sector cushion)
IMG_END_BYTES=$(( (PART2_END + 1) * 512 ))
cleanup
trap - EXIT
LOOP=""
truncate -s "$IMG_END_BYTES" "$CUSTOM_IMG"
echo "Shrunk image size: $(du -h "$CUSTOM_IMG" | awk '{print $1}') ($(stat -c%s "$CUSTOM_IMG") bytes)"

echo "Compressing $CUSTOM_IMG (this can take a while) ..."
xz -T0 -9 -k -f -c "$CUSTOM_IMG" >"$DIST/$XZ_NAME"
# Refuse to publish a tiny/corrupt xz (incomplete compress shows up as tiny + bad)
XZ_BYTES="$(stat -c%s "$DIST/$XZ_NAME")"
if ! xz -t "$DIST/$XZ_NAME" 2>/dev/null; then
  echo "ERROR: compressed image failed xz test — not writing sha256"
  exit 1
fi
if [[ "$XZ_BYTES" -lt 100000000 ]]; then
  echo "ERROR: $DIST/$XZ_NAME is only $XZ_BYTES bytes — suspiciously small; abort"
  exit 1
fi
(
  cd "$DIST"
  sha256sum "$XZ_NAME" >"${XZ_NAME}.sha256"
)

# Keep work copy for inspection; remove huge uncompressed only if xz OK
rm -f "$CUSTOM_IMG"

echo
echo "DONE:"
echo "  $DIST/$XZ_NAME ($(du -h "$DIST/$XZ_NAME" | awk '{print $1}'))"
echo "  $DIST/${XZ_NAME}.sha256"
echo "Flash with Raspberry Pi Imager → Use custom. See docs/SETUP-GUIDE.md"
echo "Rootfs shrinks for download; Pi OS resize2fs_once expands to the SD on first boot."
echo "UNTESTED on real Pi hardware until flashed and booted. Dummy-load RF only so far."
