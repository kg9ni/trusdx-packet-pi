# CAT-audio bridge — choice for nG

**Status: dummy-load lab only.** Settings below made a **local** packet
audible with the radio into a dummy load. **On-air RX and connections are
not verified.**

**[W5PL-truSDX-Driver](https://github.com/jwheeler188/W5PL-truSDX-Driver)** (jwheeler188)

## Launch used in lab (2026-12-08)

On the reference Pi station, **dummy-load** TX through the chain worked with:

```bash
# After install into ~/modems/w5pl-trusdx/linux
./trusdx.sh --alsa
```

| Setting | Detail |
|---------|--------|
| TX rate | **Default** W5PL rate (~10473). Do **not** pass `--tx-rate 4808` — lower rates sounded garbled in lab. |
| VOX | Radio **VOX must stay OFF**. Keying is CAT via **rigctld** (`station-rigctld.service`). |
| Flags | No `--vox`, no `-v`. Do not prefix `CAT_BRIDGE_CMD` with env vars (`start-cat-bridge.sh` uses the first word as the script path). |
| Audio | ALSA loopback: **`trusdx_tx`** / **`trusdx_rx`** under systemd |
| CAT serial | **`/tmp/trusdx`** → hamlib `rigctld -m 2028 -r /tmp/trusdx -t 4532` |

QtSoundModem: `PTT=HAMLIB`, `HamLibHost=127.0.0.1`, `HamLibPort=4532`, `SndRXDeviceName=trusdx_rx`, `SndTXDeviceName=trusdx_tx`.

See `scripts/install-cat-bridge.sh`, `config/cat-bridge.env.example`, `systemd/station-rigctld.service`.

## Earlier nG note (superseded in this lab)

Some nG write-ups cite ~4807.69 B/s / `--tx-rate 4808`. That path was tried
here and **garbled TX** into the dummy load; the default rate is what this
packaging uses.

## Rejected / not default

| Candidate | Verdict |
|-----------|---------|
| DL2MAN `trusdx-audio` zip | Host TX **11520** as-is — unsuitable |
| miltonics/truSDX-Linux | Documents TX **11520** — classic rate |

We consume W5PL as upstream only (no fork patches in this package).
