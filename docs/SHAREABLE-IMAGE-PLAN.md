# Shareable Pi station image — plan

**Separate project** from Ernie’s personal KG9NI-5 package  
(`~/projects/kg9ni-5-rpi-linbpq-station`). This tree may copy ideas and
Pi-proven defaults; it must **not** change that package, and Ernie’s
station must **not** depend on this one.

**Local only** for now (no GitHub/Origin remote). Do **not** publish or
upload any `.img`.

## Goal

A flashable **Raspberry Pi OS Lite 64-bit** image for **Pi 3B+** that
sets up the same *kind* of station Ernie runs:

- (tr)uSDX over USB  
- W5PL CAT-audio bridge (`--alsa`, default tx-rate)  
- `rigctld` CAT PTT (radio **VOX off**)  
- LinBPQ + QtSoundModem + Direwolf + Mercury + openNMSmodem  
- Local BBS only (no forwarding)  

The new owner fills in **their** callsign, BBS/node SSIDs, passwords,
grid, Wi‑Fi, hostname, and Linux password.

## Approach (chosen)

1. **Build from stock Raspberry Pi OS Lite arm64** (same chroot style as
   Ernie’s `scripts/image/build-image.sh`), **not** a clone of his SD.
   No personal Wi‑Fi, SSH keys, callsigns, mail, or logs in the image.
2. **First-boot configurator:** prefer a **boot-partition file**
   `station.conf` (edit on any PC after Imager, or drop in before first
   power-on) plus a tiny **local web page** if Ethernet/hotspot is up
   and the file is still incomplete. Boot file is the non-expert path.
3. **Templates** use `__PLACEHOLDER__` tokens; a generator writes
   `bpq32.cfg`, `linmail.cfg` / `BPQMail.cfg`, secrets, hostname, user
   password, Wi‑Fi NM profiles, then restarts units.
4. **Licenses:** ship GPL-friendly binaries only with notices + source
   pointers; anything unclear downloads/builds on first configured boot.

## Out of scope

- Changing Ernie’s live Pi or his KG9NI package values  
- Publishing/uploading the image  
- Creating remotes or PRs until he asks  

## Build / verify steps (this project)

| Step | What |
|------|------|
| A | Placeholder templates + `generate-station-config.py` |
| B | `station.conf` schema + first-boot systemd unit |
| C | Optional mini web configurator (localhost / LAN) |
| D | `docs/THIRD_PARTY_LICENSES.md` + setup guide for non-experts |
| E | Adapt image build/chroot: no secrets bake-in; enable first-boot |
| F | Host tests: config generation, `bash -n`, license doc |
| G | Image build when Ernie unlocks OptiPlex `sudo` (agent cannot) |

## Needs Ernie’s Pi to validate later

Numbered checklist in `docs/ernie-shareable-validation.md` (written with
the build).
