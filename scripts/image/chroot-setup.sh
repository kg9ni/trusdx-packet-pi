#!/usr/bin/env bash
# Shareable image chroot — NO personal callsigns, Wi-Fi, or passwords baked in.
# Identity comes from first-boot station.conf / web form.
# Derived from the personal package builder; does not modify that package.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
STATION_SRC="${STATION_SRC:-/opt/shareable-station-src}"
STATION_HOME="/home/station"
PKG="$STATION_HOME/shareable-station"

echo "=== shareable chroot-setup: packages + templates (no secrets) ==="

echo "packet-pi" >/etc/hostname
sed -i 's/raspberrypi/packet-pi/g' /etc/hosts 2>/dev/null || true
if grep -qE '^127\.0\.1\.1' /etc/hosts; then
  sed -i 's/^127\.0\.1\.1.*/127.0.1.1\tpacket-pi/' /etc/hosts
else
  printf '127.0.1.1\tpacket-pi\n' >>/etc/hosts
fi

apt-get update
dpkg --add-architecture armhf || true
apt-get install -y \
  openssh-server avahi-daemon libnss-mdns \
  network-manager \
  git curl wget xz-utils build-essential cmake pkg-config \
  python3 python3-pip python3-venv python3-pyaudio python3-serial \
  libasound2-dev libfftw3-dev libfftw3f3 \
  libqt5serialport5 libqt5multimedia5 libqt5widgets5 \
  libqt5serialport5-dev qtmultimedia5-dev libpulse-dev \
  xvfb x11vnc novnc websockify \
  flrig fldigi \
  ufw \
  alsa-utils pulseaudio pulseaudio-utils \
  libc6:armhf libstdc++6:armhf \
  libasound2:armhf zlib1g:armhf libpcap0.8:armhf libgcc-s1:armhf \
  libhamlib-utils \
  unzip libcap2-bin || true

apt-get install -y wsjtx || echo "NOTE: wsjtx apt package missing"

# Generic operator account (password set on first boot)
if ! id station >/dev/null 2>&1; then
  useradd -m -s /bin/bash -G dialout,audio,sudo,netdev station
fi
echo "station:station" | chpasswd
echo "station ALL=(ALL) NOPASSWD: /bin/systemctl,/usr/bin/systemctl,/usr/sbin/ufw,/usr/bin/nmcli" \
  >/etc/sudoers.d/station-shareable
chmod 440 /etc/sudoers.d/station-shareable

systemctl enable ssh || true
mkdir -p /etc/ssh/sshd_config.d
cat >/etc/ssh/sshd_config.d/99-station.conf <<'EOF'
PasswordAuthentication yes
PermitRootLogin no
EOF

# Wi-Fi country only (no SSIDs — first boot adds them)
mkdir -p /etc/NetworkManager/conf.d
printf '[device]\nwifi.country=US\n' >/etc/NetworkManager/conf.d/90-wifi-country.conf
printf '[main]\nautoconnect-retries-default=0\n' >/etc/NetworkManager/conf.d/90-wifi-retries.conf

# Copy package (templates only; never copy a real secrets.env into the image)
mkdir -p "$STATION_HOME"
rm -rf "$PKG"
cp -a "$STATION_SRC" "$PKG"
rm -f "$PKG/config/secrets.env"
cp -f "$PKG/config/station.conf.example" /boot/firmware/station.conf.example 2>/dev/null \
  || cp -f "$PKG/config/station.conf.example" /boot/station.conf.example 2>/dev/null \
  || true
chown -R station:station "$PKG"
chmod 755 "$PKG/config"

# armhf LinBPQ + CAT bridge + QtSM (no callsign apply)
sudo -u station bash -lc '
  set -e
  cd ~/shareable-station
  mkdir -p ~/linbpq ~/modems ~/station-logs ~/station-state
  bash scripts/install-linbpq.sh || true
  # Placeholder bpq until first boot
  cp -f config/templates/bpq32.cfg.template ~/linbpq/bpq32.cfg.template || true
  bash scripts/install-cat-bridge.sh || {
    git clone --depth 1 https://github.com/jwheeler188/W5PL-truSDX-Driver.git ~/modems/w5pl-trusdx || true
    cp -f config/cat-bridge.env.example config/cat-bridge.env || true
  }
  bash scripts/install-qtsoundmodem.sh || true
  bash scripts/install-qttermtcp.sh || true
  mkdir -p ~/modems/qtsoundmodem
  cp -n config/qtsoundmodem.ini.example ~/modems/qtsoundmodem/QtSoundModem.ini || true
'

apt-get install -y direwolf || sudo -u station bash -lc 'cd ~/shareable-station && bash scripts/install-direwolf.sh' || true
sudo -u station bash -lc 'cp -n ~/shareable-station/config/direwolf.conf.example ~/direwolf.conf || true'

# Mercury (GPL-3) + openNMSmodem (MIT — upstream LICENSE.md on main).
sudo -u station bash -lc '
  set -e
  cd ~/shareable-station
  bash scripts/install-mercury.sh || echo "mercury build deferred"
  bash scripts/install-opennmsmodem.sh || echo "opennmsmodem build deferred"
'

# Units: rewrite User/paths to station home
for u in station-cat-bridge station-rigctld station-linbpq station-default-modem station-admin \
         station-firstboot station-config-web; do
  if [[ -f "$PKG/systemd/${u}.service" ]]; then
    sed -e "s|/home/station/shareable-station|$PKG|g" \
        -e "s|/home/station/station-state|$STATION_HOME/station-state|g" \
        "$PKG/systemd/${u}.service" >"/etc/systemd/system/${u}.service"
  fi
done

mkdir -p "$STATION_HOME/station-state"
echo qtsoundmodem >"$STATION_HOME/station-state/default-modem"
echo packet >"$STATION_HOME/station-state/operating-mode"
chown -R station:station "$STATION_HOME/station-state"

systemctl enable station-firstboot.service || true
systemctl enable station-config-web.service || true
systemctl enable station-cat-bridge.service || true
systemctl enable station-rigctld.service || true
# linbpq/modem: enable but they need generated cfg — first boot restarts them
systemctl enable station-linbpq.service || true
systemctl enable station-default-modem.service || true

# Firewall drafts (first boot can tighten). Include :9091 for web form.
ufw --force reset || true
ufw default deny incoming || true
ufw default allow outgoing || true
for port in 22 8080 8011 9090 9091 6080; do
  ufw allow from 127.0.0.1 to any port "$port" proto tcp || true
  ufw allow from 172.20.10.0/28 to any port "$port" proto tcp || true
  ufw allow from 192.168.1.0/24 to any port "$port" proto tcp || true
done
ufw --force enable || true

# Disable interactive first-run wizard (same idea as the personal image)
systemctl mask userconfig.service 2>/dev/null || true
for cmdfile in /boot/firmware/cmdline.txt /boot/cmdline.txt; do
  if [[ -f "$cmdfile" ]]; then
    sed -i -e 's| init=/usr/lib/raspberrypi-sys-mods/firstboot||g' "$cmdfile"
  fi
done
touch /boot/firmware/ssh 2>/dev/null || touch /boot/ssh 2>/dev/null || true

cat >/etc/shareable-station-readme.txt <<'EOF'
Shareable packet station image — run first-boot via boot:/station.conf
or http://<pi>:9091/ — see /home/station/shareable-station/docs/SETUP-GUIDE.md
EOF

chmod +x "$PKG"/scripts/*.sh "$PKG"/scripts/*.py "$PKG"/admin/server.py 2>/dev/null || true
chown -R station:station "$STATION_HOME"

# Keep Raspberry Pi OS rootfs auto-expand on first boot (card size).
# We only strip the interactive first-run wizard from cmdline; leave resize2fs_once.
systemctl enable resize2fs_once.service 2>/dev/null || true

# Drop build-time bulk after modems are compiled (image size).
apt-get remove -y --purge \
  build-essential cmake pkg-config \
  libqt5serialport5-dev qtmultimedia5-dev \
  2>/dev/null || true
apt-get autoremove -y --purge || true
apt-get clean
rm -rf /var/cache/apt/archives/* /var/lib/apt/lists/* \
  /tmp/* /var/tmp/* \
  /home/station/src/opennmsmodem/build \
  /home/station/src/mercury/build \
  2>/dev/null || true

echo "=== shareable chroot-setup finished (no personal secrets) ==="
