# Shareable Pi station image — plan

Derived shareable packaging for a generic Pi + (tr)uSDX station.
Personal station trees (if any) stay separate and must not depend on this repo.

Public git: `kg9ni/trusdx-packet-pi`. Do **not** publish or upload any
`.img` unless asked. **RF status: dummy-load lab only; on-air not verified.**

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
4. **Licenses:** ship GPL-friendly binaries with notices + source pointers.
   **openNMSmodem** is **MIT** (`LICENSE.md` on upstream `main` — verified
   2026-12-08); build it in chroot like mercury and ship that notice file.

## Out of scope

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

## Needs a real Pi to validate later

Numbered checklist in `docs/pi-validation.md` (written with
the build).
