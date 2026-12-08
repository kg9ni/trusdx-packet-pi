# Shareable Pi packet station (derived project)

Local-only packaging for a **generic** Pi 3B+ + (tr)uSDX station image.

This is **not** Ernie’s personal KG9NI-5 tree. Personal station lives at:

`~/projects/kg9ni-5-rpi-linbpq-station`

Nothing there depends on this directory. Do not copy placeholders back
into the KG9NI package.

## Read first

1. `docs/SHAREABLE-IMAGE-PLAN.md` — approach  
2. `docs/SETUP-GUIDE.md` — flash + radio (VOX off, CAT via rigctld)  
3. `docs/THIRD_PARTY_LICENSES.md` — redistribution notes  
4. `docs/ernie-shareable-validation.md` — Pi-only checks  

## Quick test on the OptiPlex (no sudo / no Pi)

```bash
cd ~/projects/kg9ni-5-shareable-station
cp config/station.conf.example /tmp/station-test.conf
# edit passwords away from change-me if using --strict-passwords
python3 scripts/generate-station-config.py \
  --conf /tmp/station-test.conf \
  --out-dir /tmp/station-out
bash scripts/selftest-shareable.sh
```

## Image build

Same host needs as the KG9NI package (`qemu-user-binfmt`, `kpartx`,
**sudo**). See `docs/image-build.md`. Shareable chroot must **not** bake
personal Wi‑Fi or KG9NI callsigns — it installs templates + first-boot
units. **Do not publish** `dist/*.img*`.

## Proven radio defaults (copied as behaviour, not callsigns)

- W5PL: `trusdx.sh --alsa` (default tx-rate; no `--tx-rate 4808`)  
- `rigctld -m 2028 -r /tmp/trusdx -t 4532`  
- QtSoundModem: `trusdx_rx` / `trusdx_tx`, `PTT=HAMLIB`  
- LinBPQ timers / `FULL_CTEXT=0` / no KISS `INTERLOCK`  
