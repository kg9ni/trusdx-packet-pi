# Boot behavior and one-transmitter interlock

**Not tested** on Ernie’s Pi 3B+.

## What Ernie asked for

- **Mutually exclusive modes:** **Packet suite** (LinBPQ + modems + optional QtTermTCP) **or** one digi app — never both; never two digi apps.
- At boot: **packet suite** (toggleable); digi never at boot.
- Mode switch cleanly stops the other side and frees radio audio/CAT/PTT (`scripts/station-mode.sh`).

## Plain truth: cannot start all three packet modems at once

Direwolf needs KISS `:8001`. mercury and opennmsmodem both need VARA `:8300` / often KISS `:8100`. Only **one** process may own those ports and the CAT-audio bridge’s TX path.

So “start all modems at boot” literally is **not workable**. Closest safe design:

| At boot (default) | On demand |
|-------------------|-----------|
| CAT-audio bridge | `select-modem.sh` to change packet modem |
| LinBPQ | Digi GUIs: WSJT-X / fldigi / JS8Call-improved via admin |
| **One** default packet modem (qtsoundmodem \| direwolf \| mercury \| opennmsmodem \| **none**) | **QtTermTCP** (operator GUI — never boot) |
| | Restart / hang recovery |

Autostart toggles (admin panel + systemd enable/disable):

1. `cat-bridge`  
2. `linbpq`  
3. `default-modem` (which id, or off)

If Ernie wants “all installed and ready,” that means **binaries installed** and **LinBPQ config present**, not several modem processes running.

**Ernie’s answer:** all modems available via interlocked switch; boot default listener = **`qtsoundmodem`**. See `docs/modem-availability.md`.

## Interlock covering packet + digi GUIs

Layers:

1. **`scripts/select-modem.sh`** — flock; stops other packet modems before start.  
2. **`scripts/tx-guard.sh` / admin “start digi app”** — before starting WSJT-X/fldigi/JS8Call: stop packet modem TX path (stop active modem **or** put it idle) and refuse if another digi app already holds `tx.lock`.  
3. **LinBPQ `INTERLOCK=1` on the VARA port** (KISS port 1 has no INTERLOCK — lab default).  

4. **Single CAT-audio bridge** owns real USB; **rigctld** keys PTT over `/tmp/trusdx` (radio VOX off).

Recommended policy when starting a digi GUI:

1. Acquire `tx.lock`.  
2. `select-modem.sh stop` (frees audio/PTT).  
3. Start digi app under Xvfb/noVNC.  
4. On digi stop: release lock; optionally restart last packet modem.

Recommended policy when selecting a packet modem:

1. Stop digi apps if running.  
2. Then `select-modem.sh <id>`.

## Hang recovery

Admin panel (and CLI):

- `restart-station.sh` — restart bridge → LinBPQ → default modem (no digi GUIs).  
- Per-unit restart: bridge / linbpq / active modem.  
- “Panic stop TX” — stop all modems + digi apps; leave LinBPQ up for web.

## Pi 3B+ RAM note

Booting bridge + LinBPQ + one light modem is already tight on **1 GB**. Adding Xvfb+noVNC+WSJT-X **on demand** may OOM — see `docs/digi-apps-headless.md`.
