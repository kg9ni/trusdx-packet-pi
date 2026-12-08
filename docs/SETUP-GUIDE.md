# Set up your portable packet station (plain language)

**Status: tested on a dummy load only; on-air connections not yet verified.**
A local packet was heard with the radio into a dummy load. Real on-air
receive and connects have **not** been proven. Do your own RX and QSO
tests before relying on this for on-air use.

You will flash a microSD card, plug in a **(tr)uSDX** radio over USB, and
type your own callsign and passwords. No radio licence exam material here —
you must already have the right to transmit.

## What you need

1. Raspberry **Pi 3B+** (1 GB), power supply, Ethernet **or** Wi‑Fi.  
2. microSD card — **8 GB or larger recommended** (4 GB may work after shrink; **2 GB will not**). See docs/image-size.md.
3. PC with [Raspberry Pi Imager](https://www.raspberrypi.com/software/).  
4. (tr)uSDX on **nG** firmware, USB data cable.  
5. The shareable `.img.xz` file built on the OptiPlex (`dist/` — **not**
   published online from this project yet).

## Radio settings (important)

1. On the (tr)uSDX, turn **VOX OFF**.  
2. Leave **CAT** enabled (USB control).  
3. Do **not** use a lowered W5PL `--tx-rate` (for example 4808) — on the
   reference station that sounded garbled. The image uses the driver
   **default** rate with `--alsa`.  
4. PTT is keyed by **hamlib rigctld** (CAT), not VOX.  
5. First TX checks at **0 W** / dummy load only. On-air use is a separate
   step after you confirm receive and legal operation yourself.

## Flash the card

1. Open **Raspberry Pi Imager**.  
2. **Choose Device** → Raspberry Pi 3.  
3. **Choose OS** → **Use custom** → pick the shareable `.img.xz`.  
4. **Choose Storage** → your microSD (double-check the name).  
5. Click **Next**. You can skip Imager’s OS customisation — this image
   uses `station.conf` instead.  
6. Wait until write + verify finish, then eject the card.

## Put your identity on the card (easiest path)

1. Re-insert the card into the PC.  
2. Open the small **boot** partition (often named `bootfs`).  
3. Copy `station.conf.example` from this project to the boot partition as
   a file named exactly **`station.conf`**.  
4. Edit `station.conf` with a text editor. Fill in:
   - your callsign, BBS (`-5`) and node (`-6`) SSIDs  
   - grid square, hierarchical route (`H_ROUTE`)  
   - Linux password and LinBPQ web password (**not** the examples)  
   - optional Wi‑Fi SSID/password  
5. Eject safely.

## First power-on

1. Card in Pi, (tr)uSDX plugged into USB, Ethernet or Wi‑Fi available.  
2. Power on; wait 2–3 minutes.  
3. On a phone/PC on the same network open:
   - `http://HOSTNAME.local:8080/` (LinBPQ web), or  
   - `http://HOSTNAME.local:9091/` if you skipped `station.conf` (web form).  
4. **Success:** services stay up after reboot; you can connect and see
   your callsign in the node banner.

## If something is wrong

| Symptom | Try |
|---------|-----|
| No network | Use Ethernet first; check Wi‑Fi country / SSID spelling in `station.conf` |
| No TX | VOX off? `rigctld` running? Bridge `--alsa`? 0 W test |
| Garbled TX | Remove any `--tx-rate 4808`; use default W5PL rate |
| Still example callsign | `station.conf` missing or first-boot already marked done — see logs `/var/log/shareable-station-firstboot.log` |
