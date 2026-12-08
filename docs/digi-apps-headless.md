# Digi apps on a headless Pi (iPhone access)

Apps in this package:

| App | Upstream | Boot? | Start |
|-----|----------|-------|-------|
| **flrig** | Hamlib/fldigi project flrig | **Never** | Admin / `tx-guard.sh start flrig` |
| **fldigi** | fldigi | **Never** | Admin / `tx-guard.sh start fldigi` |
| **WSJT-X** | https://github.com/WSJTX/wsjtx | **Never** | Admin / `tx-guard.sh start wsjtx` |
| **JS8Call-improved** | https://github.com/JS8Call-improved | **Never** | Admin / `tx-guard.sh start js8call` |

**Not tested** on Pi 3B+ / nG 0.256 / iPhone.

---

## How Ernie uses them from the phone

1. Install once: `scripts/install-digi-apps.sh` (+ build JS8Call-improved / WSJT-X if needed).  
2. Admin: Safari `http://<pi-ip>:9090/` (web login).  
3. Tap **WSJT-X only** / **fldigi only** / **JS8Call only**.  
4. That enters a **digi operating mode**: stops the **entire packet suite** (LinBPQ, modems, QtTermTCP), frees radio audio/PTT, starts **only that one app** (+ flrig if checked).  
5. **Open noVNC** to use the GUI.  
6. When done: tap **Packet suite** — digi stops and LinBPQ/modem come back.  

Never run two digi apps together. Never run digi with LinBPQ. See `docs/operating-modes.md`.

---

## flrig role

flrig does **not** speak the (tr)uSDX CAT-audio stream. It is an optional CAT UI / XML-RPC helper for digi apps:

- Point flrig at the **bridge virtual CAT** port only (never the real USB while the bridge owns it).  
- Digi apps can use “Rig = Flrig”.  
- Admin default: start flrig together with the digi app checkbox.

---

## Pi 3B+ (1 GB) feasibility — Ernie said try it

| Stack | Likely | Status |
|-------|--------|--------|
| Bridge + LinBPQ + one packet modem | Marginal but plausible | **Untested** on real Pi |
| Above + Xvfb + noVNC + **one** digi GUI | High OOM / swap risk | **Untested** — try one app; reboot if frozen |
| Several GUIs at once | Not realistic | Do not try on 3B+ |

Treat digi GUIs as occasional field tools. Record what happens (worked / slow / freeze) in station notes after first Pi trial.

---

## Install notes

```bash
scripts/install-digi-apps.sh   # apt: xvfb x11vnc novnc websockify flrig fldigi (+ wsjtx if packaged)
# JS8Call-improved: build from upstream; set JS8CALL_BIN
# WSJT-X: apt or build; set WSJTX_BIN if not on PATH
```

Env overrides (optional `config/digi.env` — gitignored pattern via modem style or export):

- `FLRIG_BIN`, `FLDIGI_BIN`, `WSJTX_BIN`, `JS8CALL_BIN`  
- `DIGI_DISPLAY=:99`  
- `NOVNC_PORT=6080`

CLI:

```bash
scripts/tx-guard.sh start wsjtx
scripts/start-novnc.sh
scripts/tx-guard.sh stop
scripts/tx-guard.sh panic
```
