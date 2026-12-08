# Building the shareable Pi image

Needs a Linux PC with **sudo**, `qemu-user-binfmt` (or equivalent),
`kpartx`, and enough disk. This build does **not** bake personal Wi‑Fi
or callsigns.

```bash
git clone https://github.com/kg9ni/trusdx-packet-pi.git
cd trusdx-packet-pi
sudo -v
bash scripts/image/00-check-host.sh
bash scripts/image/build-image.sh
```

Success: `dist/shareable-pi3b-lite-….img.xz` (git-ignored).

Do not upload that file unless you mean to distribute it and have read
`THIRD_PARTY_LICENSES.md`.

Operators personalize with boot `station.conf` — see `SETUP-GUIDE.md`.
