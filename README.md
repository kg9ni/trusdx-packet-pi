# trusdx-packet-pi

Build a **portable HF packet BBS/node** on a **Raspberry Pi 3B+** with a
**(tr)uSDX** over USB — LinBPQ, QtSoundModem, Direwolf, Mercury,
openNMSmodem, W5PL CAT-audio bridge, and **rigctld** CAT PTT (radio
**VOX off**).

You flash a stock-based image (or provision from this tree), then enter
**your** callsign, passwords, grid, and Wi‑Fi. Nothing here is tied to one
operator’s identity.

**Repository:** https://github.com/kg9ni/trusdx-packet-pi  

## Status (read this)

**Tested on a dummy load only.** A local packet (`C 1 TEST`) was heard through the
chain with the radio into a dummy load. **On-air receive of real signals, and
real on-air connections to other stations, have not been verified.** Do not
treat this project as proven for on-air use until you complete your own
receive and connect tests.

## Hardware

| Item | Notes |
|------|--------|
| Raspberry Pi **3B+** (1 GB) | 64-bit Raspberry Pi OS Lite |
| **(tr)uSDX** (nG firmware) | USB data cable |
| microSD **8 GB+** (4 GB tight; 2 GB no) | See docs/image-size.md |
| Ethernet or Wi‑Fi | For first setup |

## Radio settings (required)

1. **VOX OFF** on the (tr)uSDX  
2. CAT enabled over USB  
3. Use W5PL **default** tx-rate with `--alsa` — do **not** force `--tx-rate 4808` (sounded garbled in dummy-load lab)  
4. PTT via **hamlib rigctld** (`-m 2028 -r /tmp/trusdx -t 4532`), not VOX  
5. First TX checks at **0 W** / dummy load only — see Status above  

## Flash and set up (short path)

1. Build the image on a Linux PC (needs sudo + `qemu-user-binfmt` / `kpartx`):  
   see **[docs/image-build.md](docs/image-build.md)**.  
   Output: `dist/shareable-pi3b-lite-….img.xz` (not published from CI yet).  
2. Flash with **Raspberry Pi Imager** → Use custom → that `.img.xz`.  
3. On the card’s **boot** partition, copy `config/station.conf.example` to
   **`station.conf`** and fill in your callsign, BBS/node SSIDs, passwords,
   grid, optional Wi‑Fi.  
4. Boot the Pi with the radio plugged in. Wait a few minutes.  
5. Open `http://<hostname>.local:8080/` (LinBPQ) or, if you skipped the
   file, `http://<hostname>.local:9091/` for the web form.  

Full plain-language steps: **[docs/SETUP-GUIDE.md](docs/SETUP-GUIDE.md)**.

## What’s included

- LinBPQ (local BBS only — no forwarding by default)  
- QtSoundModem (boot-default AX.25 300) + Direwolf alternate  
- Mercury + **openNMSmodem** (MIT — see licences)  
- W5PL-truSDX-Driver CAT-audio bridge  
- `rigctld` CAT PTT ordering in systemd  
- First-boot: boot `station.conf` + optional web UI on **:9091**  

## Docs

| Doc | Purpose |
|-----|---------|
| [docs/SETUP-GUIDE.md](docs/SETUP-GUIDE.md) | Flash, radio, first boot |
| [docs/SHAREABLE-IMAGE-PLAN.md](docs/SHAREABLE-IMAGE-PLAN.md) | Design / approach |
| [docs/THIRD_PARTY_LICENSES.md](docs/THIRD_PARTY_LICENSES.md) | Upstream licences (incl. openNMSmodem MIT) |
| [docs/pi-validation.md](docs/pi-validation.md) | Checks that need real hardware |
| [docs/cat-bridge-eval.md](docs/cat-bridge-eval.md) | Bridge / tx-rate / VOX notes |
| [docs/modems.md](docs/modems.md) | One modem at a time |

## Host self-test (no Pi)

```bash
git clone https://github.com/kg9ni/trusdx-packet-pi.git
cd trusdx-packet-pi
bash scripts/selftest-shareable.sh
```

## Licence notes

This packaging is for amateur radio operators. Bundled upstream projects
keep **their** licences — see `docs/THIRD_PARTY_LICENSES.md`. openNMSmodem
is **MIT** (`LICENSE.md` on upstream `main`).

## Build / publish notes

Local image builds need an unlocked sudo on the build PC. Do not upload
`.img` files unless you intend to distribute them and have checked the
licence doc. RF capability: see **Status** at the top (dummy load only).
