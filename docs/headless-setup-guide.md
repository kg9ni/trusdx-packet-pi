# Headless setup guide — KG9NI-5 / KG9NI-6 (plain language)

This walks you through building the portable packet station on a Raspberry Pi that has **no screen**. You will look at LinBPQ in Safari on your **iPhone**, using the phone’s **Personal Hotspot** Wi‑Fi (internet not required for the BBS itself).

**Before you begin:** skim `open-questions.md`. Anywhere this guide says OPEN, we are waiting on your answer and have not invented one.

**Honest limit:** these steps were written on a desktop PC. They have **not** been run end-to-end on your Pi 3B+ with your (tr)uSDX.

---

## What you are building (big picture)

1. One USB cable from the **(tr)uSDX** (firmware **nG 0.256**) to the Pi — CAT stream carries audio and control together.
2. At **boot** (each piece can be toggled later from the admin panel):
   - **CAT-audio bridge** — required when using the radio. Speaks the nG stream and makes ordinary “fake sound card” + “fake serial” devices.
   - **LinBPQ** — the node (**KG9NI-6**) and BBS (**KG9NI-5**).
   - **Exactly one packet modem** (or none): Direwolf (AX.25 300), **mercury**, or **opennmsmodem**.
3. **On demand only** (never at boot — start from the admin panel): **WSJT-X**, **fldigi**, **JS8Call-improved** (and optional **flrig**). They share the same “only one transmitter” lock as the packet modems.
4. Your phone’s hotspot is named **Ernie iPhone 17**; home Wi‑Fi **NETGEAR84** (passwords only in `secrets.env`). Pi login user **kg9ni**; LinBPQ web user **kg9ni**.
5. Safari opens the **admin panel** at `http://<pi-ip>:9090/` (Terminal / mail / config buttons → LinBPQ `:8080`; digi apps + boot toggles). No chat, no classic telnet (`TCPPORT`), no AX.IP.

---

## Part A — Prepare a Pi OS card (one-time)

1. On a computer with a screen, install **Raspberry Pi Imager** from the Raspberry Pi website.
2. Open Raspberry Pi Imager.
3. Choose your Pi model (**Raspberry Pi 3B+**).
4. Choose an OS. Prefer **Raspberry Pi OS Lite (64-bit)** (no desktop) — Ernie’s choice — so memory stays free.
5. Choose your microSD card as the destination.
6. Click the gear / OS customisation settings (wording varies by Imager version) and set:
   - Hostname: `kg9ni5` (recommended so you can try `kg9ni5.local` later)
   - Enable **SSH** (so you can fix things from another computer if needed)
   - Username and password you will remember
   - Wi‑Fi: you can leave blank for now if you will only use the iPhone hotspot later, **or** add home Wi‑Fi for the first software downloads
   - Locale / keyboard / timezone for your station
7. Write the image. Wait until Imager says it finished successfully.
8. Put the card in the Pi, plug in power, wait about two minutes for first boot.

**Success looks like:** the Pi’s green activity light blinks during boot, then settles. There is still no screen — that is normal.

---

## Part B — Reach the Pi the first time

You need **one** way in before the hotspot workflow is comfortable.

### Option 1 — Temporary home Wi‑Fi + SSH (easiest if you have home Wi‑Fi)

1. If you set home Wi‑Fi in Imager, join that same Wi‑Fi from a laptop.
2. On the laptop, open a terminal and try:
   ```bash
   ssh YOUR_USERNAME@kg9ni5.local
   ```
3. Accept the fingerprint prompt the first time. Type the password you set.

**Success looks like:** you see a Linux command prompt on the Pi.

### Option 2 — Keyboard + HDMI once

1. Plug a keyboard and monitor into the Pi.
2. Log in with the username/password from Imager.
3. Run `hostname -I` and write down the IP address.
4. You can unplug the monitor later and use SSH or the phone.

---

## Part C — Copy this project onto the Pi

From the OptiPlex (this machine), the project lives at:

`/home/kg9ni/projects/kg9ni-5-rpi-linbpq-station`

1. On the OptiPlex, if the Pi is reachable on the network:
   ```bash
   scp -r ~/projects/kg9ni-5-rpi-linbpq-station YOUR_USERNAME@kg9ni5.local:~/
   ```
2. Or copy the folder onto a USB stick and plug the stick into the Pi, then copy files into your home directory.

**Success looks like:** on the Pi, `ls ~/kg9ni-5-rpi-linbpq-station` shows `config`, `docs`, `scripts`.

---

## Part D — Install Direwolf and LinBPQ (needs download access once)

Packet radio itself can be offline forever. **Installing** software usually needs the Pi online **once** (home Wi‑Fi or phone hotspot with cellular data), unless you pre-load packages another way.

1. SSH into the Pi.
2. Make scripts runnable:
   ```bash
   cd ~/kg9ni-5-rpi-linbpq-station
   chmod +x scripts/*.sh
   ```
3. Install Direwolf:
   ```bash
   ./scripts/install-direwolf.sh
   ```
   Wait until it finishes without error.
4. Install LinBPQ:
   ```bash
   ./scripts/install-linbpq.sh
   ```
5. Copy the draft configs:
   ```bash
   cp config/bpq32.cfg ~/linbpq/bpq32.cfg
   cp config/direwolf.conf.example ~/direwolf.conf
   ```

**Success looks like:**

- `direwolf -h` prints help text.
- `ls ~/linbpq` shows `linbpq`, `HTML`, and `bpq32.cfg`.

---

## Part E — CAT-audio bridge, then fill only the known blanks

### E1 — Install a CAT-audio bridge (required; choice still OPEN)

Direwolf expects a normal sound device. Your radio sends audio inside the CAT serial stream instead. So you need a **bridge** program first.

1. Pick a bridge once you answer that item in `open-questions.md` (examples of community projects are listed in `research-notes.md` — **none tested here on your Pi**).
2. Install it using **that project’s own README** (do not invent steps from memory).
3. Plug in only the (tr)uSDX USB cable.
4. Start the bridge once by hand and confirm it stays running.
5. In another terminal, list sound devices **while the bridge is running**:
   ```bash
   aplay -l
   arecord -l
   ```
6. List serial devices:
   ```bash
   ls -l /dev/serial/by-id
   ls -l /tmp/trusdx* 2>/dev/null || true
   ```
7. Write down: real USB serial name, virtual CAT name (if any), and the sound device names the bridge created.

**Success looks like:** the bridge holds the real radio port; `aplay -l` shows a virtual/loopback-style device that was not there before the bridge started.

### E2 — Edit LinBPQ and Direwolf configs

1. Edit the web password:
   ```bash
   nano ~/linbpq/bpq32.cfg
   ```
2. Put passwords only in the secrets file (never in chat docs):
   ```bash
   cp config/secrets.env.example config/secrets.env
   nano config/secrets.env
   ```
   Fill `BPQ_WEB_PASSWORD` and `HOTSPOT_PASSWORD` (values stay on the Pi; git ignores this file). Leave `HOTSPOT_SSID` blank until you know the hotspot name.
3. Apply secrets into the working LinBPQ config:
   ```bash
   ./scripts/apply-secrets.sh ~/linbpq/bpq32.cfg
   ```
4. Grid square is already **EN52JW** in the template — edit `LOCATOR=` in `config/bpq32.cfg` when you move, then re-run apply-secrets.
5. Edit Direwolf:
   ```bash
   nano ~/direwolf.conf
   ```
6. Set `ADEVICE` to the **bridge’s** sound device from step E1 — not a Digirig card. Stock HF modem recommendation is **300 baud** (`MODEM 300`) until you choose otherwise.
7. Stop at every other `# OPEN:` comment (PTT via **CAT** through the bridge; VOX only if CAT cannot work).

### E3 — Optional flrig

1. Only if you decided you need it: install `flrig` (and `xvfb` on a headless Pi).
2. Configure flrig for the bridge’s **virtual** CAT port (TS-480 / (tr)uSDX style — match what the bridge documents).
3. Do **not** point flrig at the real `/dev/ttyUSB*` while the bridge owns it.

---

## Part F — iPhone Personal Hotspot + finding the Pi

1. On the iPhone open **Settings → Personal Hotspot**.
2. Turn **Allow Others to Join** on. Note the Wi‑Fi password.
3. Prefer the setting that maximises compatibility / 2.4 GHz if you see that option (Pi 3B+ Wi‑Fi is 2.4 GHz only).
4. On the Pi, join that hotspot Wi‑Fi.  
   - Exact clicks/commands depend on Pi OS version (OPEN). With NetworkManager many images use:
     ```bash
     nmcli device wifi list
     sudo nmcli device wifi connect "EXACT_HOTSPOT_NAME" password "HOTSPOT_PASSWORD"
     ```
5. On the Pi run:
   ```bash
   ~/kg9ni-5-rpi-linbpq-station/scripts/show-ip.sh
   ```
6. Optional hostname helper (if not already `kg9ni5`):
   ```bash
   sudo ~/kg9ni-5-rpi-linbpq-station/scripts/setup-hotspot-helpers.sh kg9ni5
   ```
7. On the iPhone, stay connected to **your own** hotspot (some phones disconnect you from browsing local devices oddly — if Safari fails, try the numeric IP).
8. Open Safari and try:
   - `http://kg9ni5.local:8080`
   - or `http://THE_IP_FROM_SHOW_IP:8080`

**Success looks like:** LinBPQ’s web page loads. You may need to sign in with username `ernie` and the password you set (unless `LOCALNET` already matches the hotspot and grants local rights — OPEN to verify).

**If the page will not load:** the Pi may not be on the hotspot, `.local` may be blocked on that iOS version, or LinBPQ is not running yet (Part G).

---

## Part G — Start the station (manual first time)

1. Plug in the **(tr)uSDX USB** cable (this is both CAT and audio for your path).
2. SSH to the Pi (from a laptop on the hotspot, or console).
3. Tell the start script how to launch your bridge (example — use your real command):
   ```bash
   export CAT_BRIDGE_CMD='…exact bridge start command…'
   ```
4. Optional flrig: only if you want it,
   ```bash
   export START_FLRIG=1
   ```
5. Start the CAT bridge + LinBPQ (no modem yet, or start modem next):
   ```bash
   ~/kg9ni-5-rpi-linbpq-station/scripts/start-station.sh
   ```
6. In another SSH session, pick **exactly one** modem (stops any other modem first):
   ```bash
   ~/kg9ni-5-rpi-linbpq-station/scripts/select-modem.sh direwolf
   # or: mercury | opennmsmodem
   ```
7. On the iPhone, join hotspot **Ernie iPhone 17**, then reload `http://kg9ni5.local:8080` (or the IP).
8. In the web UI, open **Mail** management when it appears. The first run creates `linmail.cfg`. Local-only for now (no forwarding partners).
9. Terminal for all modems: use LinBPQ’s **web Terminal**. For mercury / opennmsmodem, type `ATTACH 3` then `C <call>`. For Direwolf AX.25, connect on port 1 as usual.

**Success looks like:** web UI responds; only one modem process is running (`select-modem.sh status`); later, on-air tests work on the modem you selected.

**Firmware / radio:** (tr)uSDX **VOX off**; CAT keying via **rigctld**; W5PL bridge with **default** tx-rate (`--alsa`, no `--tx-rate 4808`). See `docs/cat-bridge-eval.md`.

To stop: in the start-station terminal press `Ctrl+C`.

---

## Part H — Optional auto-start on boot

Only after a manual start works:

1. Edit `systemd/cat-bridge.service`, `systemd/direwolf.service`, and `systemd/linbpq.service` — replace `CHANGE_ME_*` placeholders and set the real bridge command.
2. Copy them into place:
   ```bash
   sudo cp ~/kg9ni-5-rpi-linbpq-station/systemd/*.service /etc/systemd/system/
   sudo systemctl daemon-reload
   sudo systemctl enable --now cat-bridge.service
   sudo systemctl enable --now direwolf.service
   sudo systemctl enable --now linbpq.service
   ```
3. Check status:
   ```bash
   systemctl status cat-bridge.service
   systemctl status direwolf.service
   systemctl status linbpq.service
   ```
4. Leave flrig out of boot services unless you decided you need it.

---

## Part I — Quick safety checklist (Ernie’s rules)

Open `~/linbpq/bpq32.cfg` and confirm:

| Should be present | Should be absent |
|-------------------|------------------|
| `NODECALL=KG9NI-6` | `TCPPORT=` (classic telnet — not needed; see `docs/linbpq-telnet-ports.md`) |
| BBS application `KG9NI-5` | *(keep)* `FBBPORT=8011` for QtTermTCP — do **not** omit |
| `LINMAIL` | Any `AXIP` / AX.IP port |
| `HTTPPORT=8080` | `LINCHAT` or `APPLICATION … CHAT` |
| Direwolf KISS `TCPPORT=8001` under the **radio** port | CMS / Winlink internet gateway lines |

The web feature still uses LinBPQ’s “Telnet driver” **name** in the config — that is normal. What matters is we did **not** set `TCPPORT` for logins.

---

## Part J — What “offline store and forward” means day to day

- People (or other BBSs) connect **over the radio** to **KG9NI-5**.
- Messages and bulletins are saved on the Pi’s microSD card.
- No internet is required for that.
- Forwarding partners, if any, are configured later in the Mail web pages with radio connect scripts — not AX.IP for this design.

---

## Troubleshooting cheat sheet

| Problem | What to try |
|---------|-------------|
| Cannot SSH / no `.local` | Run `show-ip.sh` with a monitor once; use the numeric IP |
| Safari cannot open page | Confirm hotspot join; confirm LinBPQ running; try IP:8080 |
| Direwolf cannot open audio | Is the **CAT-audio bridge** running? Re-check `aplay -l` / `arecord -l` and set `ADEVICE` to the bridge device |
| Radio never transmits | Confirm CAT PTT through the bridge virtual port; do not open the real USB serial twice; flrig alone will not stream audio |
| Bridge fights ModemManager / brltty | Some Linux installs grab CH340 ports — follow your bridge’s udev notes (OPEN until seen on your Pi) |
| Pi runs out of memory | Stay on Lite OS; skip flrig/Xvfb if you can; do not install a desktop; start only bridge+Direwolf+LinBPQ |

---

## When you are stuck

Write down:

1. What you were doing (step letter/number).
2. The exact message on the screen.
3. Answers you already know from `open-questions.md`.

Bring those back and we can adjust the configs **without** guessing the radio wiring.
