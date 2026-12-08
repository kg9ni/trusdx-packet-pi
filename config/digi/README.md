# Digi seed configs (Pi)

Modeled on OptiPlex `~/.config/WSJT-X.ini`, `~/.config/JS8Call.ini`,
`~/.fldigi/`, `~/.flrig/` — callsign **KG9NI**, grid **EN52JW**, CAT via
**flrig → 127.0.0.1:12345**, audio **trusdx_rx / trusdx_tx** (ALSA bridge mode).

OptiPlex-specific USB codec names, `/dev/ttyS0`, `/dev/ttyUSB0` direct radio,
and VOX-only PTT were **not** copied.

Install on Pi: `bash scripts/install-digi-configs.sh`

## Still need the apps themselves?

| App | On current flashed image | How to get it |
|-----|--------------------------|---------------|
| fldigi / flrig | Usually yes (apt in image) | `sudo apt-get install -y fldigi flrig` if missing |
| WSJT-X | Maybe (apt best-effort) | `sudo apt-get install -y wsjtx` or build from source |
| JS8Call-improved | **No** (README stub only) | Build from https://github.com/JS8Call-improved ; put `js8call` on PATH or set `JS8CALL_BIN` |

After install, start digi from admin (:9090) one app at a time; confirm audio names
match the bridge (`trusdx_*` for ALSA, or `TRUSDX` / `Monitor of TRUSDX` for Pulse).
