# Flash the ready-made card and first boot (plain language)

This is the path once a file like  
`dist/kg9ni5-pi3b-lite-….img.xz`  
exists on the OptiPlex. If that file is missing, build it first (needs your sudo password on the OptiPlex) — see **`docs/image-build.md`**.

### If the Pi is stuck on the blue first-run wizard (HDMI)

**Do not create a second login in the wizard.** User **kg9ni** is already on the image.

1. On the Pi keyboard press **Ctrl+Alt+F2** (hold Ctrl and Alt, tap F2).  
2. Login: user `kg9ni` — password `kg9ni`  
3. Run (password `kg9ni` again for sudo):

```bash
sudo bash -c 'raspi-config nonint do_wifi_country US; rfkill unblock all; systemctl mask userconfig; systemctl stop userconfig; for c in /boot/firmware/cmdline.txt /boot/cmdline.txt; do [ -f "$c" ]&&sed -i "s| init=/usr/lib/raspberrypi-sys-mods/firstboot||g" "$c"; done; mkdir -p /etc/NetworkManager/conf.d; printf "[main]\nautoconnect-retries-default=0\n" >/etc/NetworkManager/conf.d/90-kg9ni-wifi-retries.conf; printf "[device]\nwifi.country=US\n" >/etc/NetworkManager/conf.d/90-kg9ni-wifi-country.conf; echo -e "country=US\nctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev\nupdate_config=1" >/etc/wpa_supplicant/wpa_supplicant.conf; for f in /etc/NetworkManager/system-connections/*.nmconnection; do grep -q autoconnect-retries= "$f"&&sed -i "s/^autoconnect-retries=.*/autoconnect-retries=0/" "$f"||sed -i "/^\[connection\]/a autoconnect-retries=0" "$f"; done; systemctl restart NetworkManager; sleep 2; hostname -I; nmcli d'
```

4. Write down the **Ethernet IP** from `hostname -I`. On the OptiPlex/phone open `http://THAT-IP:9090/`  
5. Optional reboot: `sudo reboot` then Ctrl+Alt+F2 again if the blue screen returns (masked userconfig should stop it).

Full script (future images / after you copy the package): `scripts/fix-pi-console-boot.sh`

### If you can mount the SD on the OptiPlex instead

```bash
cd ~/projects/kg9ni-5-rpi-linbpq-station
lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL
sudo bash scripts/image/fix-sd-wifi-boot.sh
```

**Ubuntu 26.04 (resolute) host packages** — do **not** install `qemu-user-static` by name (virtual / no candidate). Use:

```bash
sudo apt-get update
sudo apt-get install -y qemu-user-binfmt kpartx parted rsync xz-utils wget
```

Then `sudo -v`, `bash scripts/image/00-check-host.sh`, and `bash scripts/image/build-image.sh`.

---

## A. Flash the SD card (on the OptiPlex or any PC)

1. **Get a microSD card** (16 GB or larger is safer).  
2. **Open Raspberry Pi Imager** (from the Raspberry Pi website if you do not have it).  
3. Click **Choose Device** → pick **Raspberry Pi 3**.  
4. Click **Choose OS** → scroll to the bottom → **Use custom** → select the  
   `kg9ni5-pi3b-lite-….img.xz` file from  
   `/home/kg9ni/projects/kg9ni-5-rpi-linbpq-station/dist/`.  
5. Click **Choose Storage** → select your microSD card (double-check the name so you do not wipe the wrong disk).  
6. Click **Next**. If Imager offers OS customisation, you can skip it — the image already has user **kg9ni**, Wi‑Fi, and SSH.  
7. Confirm you want to erase the card and wait until Imager says it finished.  
   **Success:** Imager reports write + verify complete; you can eject the card safely.

---

## B. First boot on the Pi

1. Put the card in the **Pi 3B+**, plug in Ethernet **or** be near **NETGEAR84** / your iPhone hotspot **Ernie iPhone 17**, plug in power.  
2. Wait about **2–3 minutes** the first time.  
3. On your **iPhone** (joined to the same Wi‑Fi as the Pi), open Safari and try:
   - `http://kg9ni-5.local:9090/`  
   - or `http://kg9ni-5.local:8080/` (LinBPQ web)  
   **Success:** Safari asks for username **kg9ni** and the web password (same as in your secrets file).  
4. If `.local` does not work, find the Pi’s address:
   - From another computer on the same Wi‑Fi:  
     `ssh kg9ni@kg9ni-5.local`  
     password: **kg9ni**  
   - Then run `hostname -I` and open `http://THAT-ADDRESS:9090/` on the phone.  
5. On the admin page, confirm **Current mode** is **packet** (packet suite should autostart).  

---

## C. First-boot checklist (only on real hardware)

Do these after the Pi is reachable. Keep radio power at **0 W** / use a dummy load until TX looks right.

1. **Confirm Wi‑Fi** — you are on hotspot or home as expected. If the phone cannot reach the Pi, SSH in and check:  
   `nmcli device wifi` and `ip -br addr`.  
   **Hotspot off at boot?** The Pi should keep trying and join when you turn the hotspot on (no power-cycle). On the image you already flashed, run once after you can reach the Pi (home Wi‑Fi is fine):  
   `bash ~/kg9ni-5-rpi-linbpq-station/scripts/fix-wifi-autoconnect.sh`  
   (Newer rebuilds bake this in. If you are already on home Wi‑Fi, the Pi stays there until that link drops — it will not jump to the iPhone just because the hotspot appears.)  
2. **Confirm firewall subnets** — drafts are iPhone `172.20.10.0/28` and home `192.168.1.0/24`. If your router uses something else, run:  
   `HOTSPOT_NET=… HOME_NET=… bash ~/kg9ni-5-rpi-linbpq-station/scripts/install-firewall.sh`  
3. **Plug in the (tr)uSDX.** On the radio: **VOX off**, CAT enabled. Bridge uses W5PL **default** tx-rate (`--alsa` only).  
4. Confirm **`kg9ni5-rigctld`** is active (CAT PTT on `:4532`). ALSA names: **`trusdx_tx` / `trusdx_rx`**, CAT **`/tmp/trusdx`**. QtSoundModem should use `PTT=HAMLIB` → `127.0.0.1:4532`.  
5. **LinBPQ mail/terminal** from the admin buttons (port 8080).  

6. **Optional digi:** admin → **WSJT-X only** / **fldigi only** / **JS8Call only** (stops packet suite). If JS8Call is missing, build it once on the Pi (see package digi docs).  
7. **Optional QtTermTCP:** only in packet mode → Start QtTermTCP → Open noVNC → connect to `127.0.0.1:8011`.  

---

## D. If something goes wrong

| Problem | What to try |
|---------|-------------|
| No `kg9ni-5.local` | Use IP from `hostname -I` over SSH; check phone is on same Wi‑Fi |
| Cannot SSH | Confirm card flashed fully; wait longer; try home Wi‑Fi first |
| Admin page blank / 401 | User **kg9ni** + web password from secrets; try port **9090** |
| No radio audio | Bridge running? USB cable data-capable? 0 W test first |
| Pi freezes in digi mode | Reboot; use digi one app at a time only (1 GB RAM) |

---

## What is still untested

This whole image path on a **real Pi 3B+**, real **nG** radio, and your **iPhone** — until you flash and boot. The OptiPlex may also still need a successful `build-image.sh` run with sudo (see `docs/image-build.md`).
