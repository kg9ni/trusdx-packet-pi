# Building the shareable Pi image (OptiPlex)

Same host tools as Ernie’s personal image build (`qemu-user-binfmt`,
`kpartx`, sudo). **Difference:** this build does **not** read
`secrets.env` and does **not** bake Wi‑Fi or callsigns.

```bash
cd ~/projects/kg9ni-5-shareable-station
sudo -v
bash scripts/image/00-check-host.sh
bash scripts/image/build-image.sh
```

Success: `dist/shareable-pi3b-lite-….img.xz` (git-ignored).

**Do not upload or publish** that file unless Ernie asks.

Operators personalize with boot `station.conf` — `docs/SETUP-GUIDE.md`.
