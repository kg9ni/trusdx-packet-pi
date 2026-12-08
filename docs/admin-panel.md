# Thin Safari admin panel

Audience: Ernie on iPhone Safari over Personal Hotspot **Ernie iPhone 17** (or home Wi‑Fi **NETGEAR84**). Local/hotspot only — no public expose.

## What it does

| Need | How |
|------|-----|
| Show / switch **operating mode** | Packet suite vs WSJT-X / fldigi / JS8Call only (`station-mode.sh`) |
| Connect / mail / config | LinBPQ web `:8080` — **packet mode only** |
| Boot toggles | packet-suite autostart (bridge, LinBPQ, default modem) |
| Packet modem switch | inside packet mode only |
| QtTermTCP | packet mode only + noVNC |
| Digi | exclusive mode — stops whole packet suite first |
| Panic / idle | stop packet suite + digi |

## Boot vs on-demand

| Component | Boot? |
|-----------|-------|
| CAT bridge, LinBPQ, one default modem | Allowed (toggles in panel) |
| Admin panel itself (`kg9ni5-admin`) | Allowed (operator UI only — does not start digi) |
| WSJT-X / fldigi / JS8Call-improved / flrig / QtTermTCP | **Never** |

## Run

```bash
# secrets.env must have BPQ_WEB_USER / BPQ_WEB_PASSWORD
scripts/install-admin.sh
# Safari: http://<pi-ip>:9090/
# or foreground: python3 admin/server.py
```

Auth: HTTP Basic using the **same** LinBPQ web credentials from `secrets.env` (default choice; change later if Ernie wants a separate admin password).

## Files

| Path | Role |
|------|------|
| `admin/server.py` | Stdlib HTTP + JSON API |
| `admin/index.html` | Phone UI |
| `scripts/admin-status.sh` | Status probe |
| `scripts/start-novnc.sh` | Xvfb/x11vnc/websockify |
| `scripts/tx-guard.sh` | Digi start/stop + interlock |
| `scripts/set-autostart.sh` | Boot toggles |
| `systemd/kg9ni5-admin.service` | Optional autostart of admin only |

## API (all require Basic auth)

- `GET /api/status` (includes `operating_mode`)
- `POST /api/mode` `{ "mode": "packet\|idle\|digi:wsjtx\|digi:fldigi\|digi:js8call", "with_flrig": true }`
- `POST /api/modem` … (packet mode; auto-enters packet if needed)
- `POST /api/digi/start` / `digi/stop` (wrappers around mode switch)
- `POST /api/novnc/start`, `qttermtcp/start|stop`, `autostart`, `restart`, `panic`

## Limits

- LinBPQ HTML deep-link paths depend on `HTMLPages.zip`; Home always works.  
- Admin `:9090` / noVNC `:6080` / FBB `:8011` / web `:8080` — use `scripts/install-firewall.sh` (hotspot + home + localhost).  
- noVNC has no separate password by default (admin Basic auth is separate).  
- Not tested on Pi 3B+ / iPhone Safari yet.
