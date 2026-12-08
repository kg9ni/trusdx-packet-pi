# Research notes — stock KG9NI-5 Pi LinBPQ station

Prepared for a Raspberry Pi 3B+ (1 GB RAM), headless, offline-capable, portable. Goal: BBS **KG9NI-5**, node **KG9NI-6**, radio **(tr)uSDX**, GUI only via LinBPQ web on iPhone Personal Hotspot. No chat, no telnet listener, no AX.IP.

**Status:** desk research only. Nothing here was verified on Ernie’s Pi or radio.

---

## 1. Recommended stock stack (with Ernie’s CAT-stream radio path)

Ernie’s answer (2026-12-08): the (tr)uSDX talks to the Pi over its **USB CAT stream** (one serial/USB cable carries CAT + audio). Run **flrig if needed** (optional helper, not a substitute for the audio bridge — see §4).

The documented path for a Pi packet BBS/node on that radio path is:

1. **Raspberry Pi OS** (Lite / no desktop) — keeps RAM free on a 1 GB Pi 3B+.
2. **CAT-audio bridge** — one program that owns the radio’s real USB serial port, speaks the (tr)uSDX `UA1`/`UA2`/`US` streaming protocol, and presents **ordinary** virtual CAT + virtual sound devices to everything else. Direwolf does **not** speak that protocol itself.
3. **Direwolf** — soft TNC that reads/writes the bridge’s virtual sound device and speaks KISS over TCP (default port **8001**).
4. **LinBPQ** ARM binary **`pilinbpq`** from John Wiseman (G8BPQ), renamed to `linbpq`.
5. LinBPQ radio port = **KISS over TCP** to Direwolf on `127.0.0.1:8001`.
6. LinBPQ management = **web server** (`HTTPPORT`) inside the **Telnet driver** block — omit `TCPPORT` (classic telnet). Keep `FBBPORT=8011` for QtTermTCP (Ernie’s choice). See `docs/linbpq-telnet-ports.md`.
7. **flrig** — optional; only if you want its CAT front-end. On a headless Pi it needs a fake display (Xvfb) or remote GUI. It must talk to the bridge’s **virtual** CAT port, never open the real USB port while the bridge owns it.

Why this stack (not a hardware TNC / not Digirig for this station): (tr)uSDX has no built-in packet TNC, and Ernie chose CAT streaming instead of a separate USB sound card.

Alternatives (separate sound interface, UZ7HO Soundmodem, hardware KISS TNCs) are out of scope unless Ernie changes the radio path.

Official / primary references:

- Installing LinBPQ: https://www.cantab.net/users/john.wiseman/Documents/InstallingLINBPQ.html  
- KISS ports (TCP to Direwolf): https://www.cantab.net/users/john.wiseman/Documents/KISS.html  
- Telnet driver / HTTP: https://www.cantab.net/users/john.wiseman/Documents/TelnetServer.htm  
- Web server notes: https://www.cantab.net/users/john.wiseman/Documents/BPQWebServer.html  
- Direwolf project: https://github.com/wb2osz/direwolf  

Community walkthroughs (useful, not gospel): packet-radio.net Direwolf+LinBPQ guide; TheModernHam LinBPQ install; FARPN Pi packet tutorial.

---

## 2. LinBPQ for ARM (Raspberry Pi)

| Item | Stock practice |
|------|----------------|
| Binary | `http://www.cantab.net/users/john.wiseman/Downloads/Beta/pilinbpq` |
| Rename | `mv pilinbpq linbpq` then `chmod +x linbpq` |
| Caps (optional but usual) | `sudo setcap "CAP_NET_ADMIN=ep CAP_NET_RAW=ep CAP_NET_BIND_SERVICE=ep" linbpq` |
| Web files | Unzip `HTMLPages.zip` into a capital-`HTML/` directory next to the binary |
| Config file | `bpq32.cfg` beside the binary (name is case-sensitive) |
| BBS config | Auto-created `linmail.cfg` on first mail start; edit mainly via web UI |
| Enable BBS | `LINMAIL` in `bpq32.cfg` and/or run `./linbpq mail`; plus `APPLICATION n,BBS,…` |
| Enable chat | Do **not** add `LINCHAT` or a CHAT `APPLICATION` (Ernie’s requirement) |

**Pi 3B+ / 1 GB notes**

- Ernie: **64-bit** Raspberry Pi OS Lite (no desktop). LinBPQ ARM binary is often still **`pilinbpq` (armhf)** needing multiarch libs on aarch64 — **confirm on the Pi** (OPEN if a native aarch64 LinBPQ build is preferred).
- Avoid a desktop; web UI runs on the phone.
- **One modem at a time** via `scripts/select-modem.sh` (direwolf / mercury / opennmsmodem). See `docs/modems.md`.
- Start CAT-audio bridge, then the selected modem, then LinBPQ.

**Untested here:** exact current `pilinbpq` build date, library dependencies on the newest Raspberry Pi OS release, and memory headroom with Direwolf + LinBPQ + Wi-Fi on 1 GB.

---

## 3. Sound-card TNC: Direwolf → LinBPQ

Minimal LinBPQ side (from G8BPQ KISS docs; Direwolf default TCP KISS is 8001):

```
PORT
 ID=Radio via Direwolf
 TYPE=ASYNC
 PROTOCOL=KISS
 IPADDR=127.0.0.1
 TCPPORT=8001
 CHANNEL=A
 KISSOPTIONS=NOPARAMS
ENDPORT
```

Direwolf side (conceptually) on the CAT-stream path:

- `ADEVICE` = the **bridge’s virtual** ALSA/Pulse/PipeWire device — **not** a Digirig/`plughw` USB sound card (unless Ernie later adds one). Exact device name is OPEN until a bridge is chosen and running.
- `MYCALL` = station identity for Direwolf (often the node or radio call; finalize after open questions).
- `MODEM` = baud/mode (e.g. 300 for HF AFSK, 1200 for VHF FM) — **unknown until band/mode is chosen**.
- `PTT …` = normally CAT through the bridge’s virtual serial / hamlib / flrig XML-RPC — **exact Direwolf line is OPEN** until bridge + optional flrig layout is fixed.
- `AGWPORT` / `KISSPORT` — keep KISS on **8001** to match LinBPQ, or change both sides together.
- Disable APRS-oriented lines if you only want a BBS/node (optional cleanup).

Timing (`TXDELAY`, `PACLEN`, `MAXFRAME`, etc.) depends on band and radio keying delay — leave conservative HF-ish defaults until on-air tests.

---

## 4. (tr)uSDX CAT stream — firmware **nG 0.256**

**Chosen path (Ernie):** one USB cable; CAT + audio streaming. Firmware **nG 0.256** (forum: https://forum.dl2man.de/viewtopic.php?t=1916 ; manual edition for nG0.256: https://dl2man.de/ng/ ).

### What nG 0.256 does on the wire (from dl2man.de/ng §8–9)

- **Line:** USB-CDC serial, **115200** 8N1 (true crystal rate slightly low; same as 2.00x family).
- **Enable stream:** `UA1;` (speaker on) or `UA2;` (speaker off). Radio answers, sends `US`, then RX audio.
- **RX audio:** continuous **8-bit unsigned** (mid 128) at **7812.5 bytes/s**. Value `0x3B` (`;`) is remapped so `;` in the stream always delimits commands.
- **PTT / TX:** host sends `TX0;` (or `TX;`) — no answer; then transmit audio. First TX audio byte with high bit set starts the stream; end stream with `;`, then `RX;` and re-enable `UA2;`/`UA1;` for RX.
- **TX audio rate:** classic notes cite ~11520; some nG docs cite ~4808. **KG9NI-5 Pi-proven:** W5PL **default** tx-rate (~10473) with `--alsa` — `--tx-rate 4808` garbled on air. Radio **VOX off**; CAT PTT via **rigctld**.
- **Level (nG):** `AG0nn;` / `GTn;` during stream (no answer). Digital: set AGC to DIGI in the radio menu; USB TX audio level is fixed; USB RX level follows VOL/AGC.
- Classic CAT subset remains Kenwood **TS-480**-like (`FA`, `MD`, `TX0`, `RX`, …). Older overview: https://dl2man.de/5-trusdx-details/

### What Direwolf / mercury / opennmsmodem / flrig do *not* do

| Program | Speaks nG `UA*`/`US` stream? | Role |
|---------|------------------------------|------|
| Direwolf / mercury / opennmsmodem | **No** | Need normal sound + CAT/PTT from a bridge |
| **flrig** | **No** audio stream | Optional CAT UI only (OPEN whether Ernie wants it) |
| **CAT-audio bridge** | **Yes** — required | Owns real USB serial; virtual audio + virtual CAT |

### Bridge choice for nG 0.256

Must: open the radio USB port alone; implement `UA1`/`UA2`/`TX0`/`RX` streaming; present ALSA/Pulse devices + virtual serial for modems; use W5PL **default** tx-rate on this station (see `docs/cat-bridge-eval.md`).

| Candidate | Notes for nG | Certainty |
|-----------|--------------|-----------|
| [jwheeler188/W5PL-truSDX-Driver](https://github.com/jwheeler188/W5PL-truSDX-Driver) | Documents CAT streaming; TX rate notes in its manual historically tracked DL2MAN; **confirm it matches nG 4807.69 TX** before Pi use. Linux path exists; author notes Linux less tested. | Experimental until proven on nG 0.256 + Pi |
| [miltonics/truSDX-Linux](https://github.com/miltonics/truSDX-Linux) | TS-480 + UA streaming; check whether TX pacing is nG-aware | Untested here on nG 0.256 |
| Other / DL2MAN-linked host drivers | Only if they document nG TX rate | Not pinned |

**Chosen:** **W5PL-truSDX-Driver** with `./trusdx.sh --alsa` (default tx-rate) + **rigctld** CAT PTT (`docs/cat-bridge-eval.md`). Pi-proven 2026-12-08.

### Start order

**Boot / TX-ready (default):**

1. Plug in (tr)uSDX (nG 0.256).
2. Start **CAT-audio bridge**.
3. Start **LinBPQ** (KISS and/or VARA ports).
4. Optionally start **one** packet modem via `select-modem.sh` / default-modem unit.

**On demand only (never at boot):** WSJT-X / fldigi / JS8Call-improved via `tx-guard.sh` (stops packet modem first). Optional **flrig** with digi session → virtual CAT only.

See `docs/boot-and-interlock.md`, `docs/digi-apps-headless.md`, `docs/cat-bridge-eval.md`.

---

## 5. Keeping telnet / AX.IP / chat off while keeping the web UI

Facts from G8BPQ docs:

- The **web server is part of the Telnet driver**. You still need a `DRIVER=Telnet` port with `HTTPPORT=…` and at least one `USER=…,,SYSOP` line for management sign-in from the phone.
- **`TCPPORT`** opens the interactive telnet session port. **Omit it** so classic telnet logins are not offered.
- **`FBBPORT`** is for FBB-style / QtTermTCP Host sessions. **Keep `FBBPORT=8011`** on this station.
- **Do not** add an AX.IP / AXIP port block.
- **Do not** add `LINCHAT` or `APPLICATION …,CHAT,…`.
- Do **not** enable CMS / Winlink telnet-gateway lines unless Ernie later asks for internet mail gateways (conflicts with “fully offline-capable / no internet needed” as the primary design).

Local store-and-forward of messages and bulletins works over the **radio KISS port** once `LINMAIL` / BBS application is enabled. Partner forwarding is configured later in the BBS web UI (`linmail.cfg`) when partners are known — not invented here.

---

## 6. iPhone Personal Hotspot — join and find the Pi

### Joining

1. On the iPhone: Settings → Personal Hotspot → allow others to join; note Wi-Fi password.
2. On the Pi: join that SSID with NetworkManager (`nmcli`) or `wpa_supplicant` (exact tool depends on Pi OS version — open question).
3. Maximise Max compatibility / 2.4 GHz if the Pi has trouble with the hotspot (Pi 3B+ is 2.4 GHz Wi-Fi only).

### Finding the address from the phone (stable preferences)

| Method | Notes |
|--------|--------|
| **mDNS / `.local` name** | Set a unique hostname (e.g. `kg9ni5`). Then try `http://kg9ni5.local:8080` in Safari. Raspberry Pi OS usually ships Avahi. **Works on many modern iOS hotspot setups; not guaranteed on every iOS version.** |
| **Printed IP helper** | Script on the Pi that shows `wlan0` address (see `scripts/show-ip.sh`). Needs a one-time HDMI/SSH path, or OLED/serial later. |
| **Network scanner app** | On the iPhone, scan the hotspot subnet for the hostname or open port 8080. |
| **iPhone hotspot subnet** | Often `172.20.10.0/28` with the phone as `.1` — **verify; do not hard-code as truth.** |

For web SYSOP convenience, set `LOCALNET=` to the hotspot subnet once confirmed so Safari on the phone is treated as “local” by LinBPQ’s web server.

**Offline:** Personal Hotspot can provide a local Wi-Fi LAN even when the phone has no cellular data; phone and Pi talk to each other on that LAN. Confirm on Ernie’s iOS version (client-to-client behavior has varied historically).

---

## 7. What offline store-and-forward needs

- LinBPQ node + mail (`LINMAIL`) running.
- Radio port up (Direwolf + audio + PTT working).
- Users connect over RF to the BBS application (KG9NI-5).
- Bulletins/personal mail stored on the Pi’s disk in LinBPQ mail files.
- Forwarding to other BBSs: configure later in Mail Management when partner callsigns and paths are known (radio connect scripts — not AX.IP for this design).

No internet is required for local BBS use or RF forwarding.

---

## 8. Explicitly untested

- Entire stack on a Pi 3B+ with 1 GB RAM under current Raspberry Pi OS.
- CAT-audio bridge ↔ Direwolf ↔ LinBPQ with Ernie’s (tr)uSDX firmware.
- Whether flrig (with or without Xvfb) is useful or harmful beside the chosen bridge.
- Exact virtual `ADEVICE` name and Direwolf `PTT` line for the chosen bridge.
- iPhone Personal Hotspot + Safari → LinBPQ on Ernie’s phone/OS.
- On-air decode/encode levels, TXDELAY, and baud choice (8-bit CAT audio is a lower dynamic range than a normal sound card — effect on 300-baud HF packet is **unknown here**).
- First-boot `linmail.cfg` defaults for hierarchical address / house-keeping until edited in the web UI.
