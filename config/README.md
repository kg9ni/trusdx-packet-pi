# Config layout (shareable)

| Path | Role |
|------|------|
| `station.conf.example` | Copied to SD **boot** partition as `station.conf` |
| `templates/` | Placeholders for first-boot generator |
| `qtsoundmodem.ini.example` | ALSA + HAMLIB defaults (no callsign) |
| `cat-bridge.env.example` | `trusdx.sh --alsa` only |
| `bpq32.cfg` / `*Mail*` | **Not authoritative** here — generated on first boot |

Ernie’s real KG9NI files stay in `~/projects/kg9ni-5-rpi-linbpq-station`.
