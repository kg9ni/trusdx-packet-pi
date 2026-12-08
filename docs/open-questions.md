# Open questions / follow-ups

## Answered (Ernie 2026-12-08) — recorded

- **FBBPORT=8011** yes; **no TCPPORT**; firewall localhost + hotspot + home only.
- **QtTermTCP on the Pi** (Xvfb/noVNC from iPhone).
- **Boot:** packet suite (default modem **QtSoundModem**); digi never at boot.
- **Exclusive modes:** packet suite **or** one digi app — never concurrent (`docs/operating-modes.md`).
- Packet modems all **available via switch** inside packet suite only.
- **CAT bridge:** **W5PL-truSDX-Driver** with **`--alsa`**, **default** tx-rate (~10473; not 4808), **VOX off**, CAT via **rigctld**.
- Admin `:9090` + noVNC `:6080` on hotspot/home only; login = web user/password.
- **Try** WSJT-X / fldigi / JS8Call-improved on Pi 3B+; document RAM risk (still untested on real Pi).

Also previously answered: nG 0.256 CAT stream; PTT CAT preferred; bands 80/40/30/20; Pi 64-bit; grid EN52JW; secrets file; hotspot Ernie iPhone 17; home NETGEAR84; Pi user kg9ni; web user kg9ni; local BBS only; mercury retries 20; opennmsmodem registered + retries 20; no Data2G/xara.

## Still confirm on the real Pi (not design choices)

1. Exact **hotspot** and **home** IP subnets (drafts `172.20.10.0/28` and `192.168.1.0/24`) for firewall + `LOCALNET`.
2. After W5PL runs: confirm device names **`TRUSDX` / `Monitor of TRUSDX` / `/tmp/trusdx`** on that Pi OS.
3. **opennmsmodem** build really has `-DOPENNMSMODEM_REGISTERED=ON`.
4. Other SSIDs besides KG9NI-5 / KG9NI-6?
5. Later: hierarchical address / who may post bulletins?
6. **UNCERTAIN (docs say no):** if web Terminal ever misbehaves without `TCPPORT`, enable `TCPPORT=8010` and keep firewall **127.0.0.1 only** (`docs/linbpq-telnet-ports.md`).

## Out of scope unless you ask

- Classic telnet (`TCPPORT`), AX.IP, chat, Winlink CMS, Data2G/xara  
- Editing OptiPlex QtSM/QtTerm installs or upstream PRs  
- Autostart of digi GUIs or QtTermTCP  
