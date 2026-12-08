# QtSoundModem + QtTermTCP (OptiPlex inspection + Pi research)

Read-only look at Ernie’s OptiPlex installs. **No changes** were made to those trees.

## What “soundmodem” is on this OptiPlex

It is **not** Thomas Sailer’s classic Linux `soundmodem` package.

It is **QtSoundModem** — G8BPQ’s Qt port of **UZ7HO SoundModem**:

| Item | OptiPlex fact |
|------|----------------|
| Product | QtSoundModem (“G8BPQ's port of UZ7HO's Soundmodem”) |
| HF binary | `/home/kg9ni/HF_QtSoundModem/QtSoundModem64` |
| Dual launcher | `/home/kg9ni/qtsm_dual/` (HF SignaLink + VHF Digirig) |
| Version string in HF binary | **0.0.0.76** |
| Arch | **x86-64** (will not run on Pi aarch64 as-is) |
| HF modem | `ModemType1=0` → **AFSK AX.25 300 baud** (`PACKET_300` / “AFSK AX.25 300bd”) |
| HF host APIs | AGW **9000**, KISS **9001** (HF_QtSoundModem.ini) |
| Headless hint | Binary supports **`nogui`** / “Running in non-GUI Mode” |

Official docs: https://www.cantab.net/users/john.wiseman/Documents/QtSoundModem.html  
Pi 64-bit binary: https://www.cantab.net/users/john.wiseman/Downloads/Beta/piQtSoundModem64

Direwolf remains a fine alternate for AX.25 300 on the Pi.

---

## QtTermTCP on this OptiPlex

| Item | OptiPlex fact |
|------|----------------|
| Binary | `/home/kg9ni/HF_QtTermTCP/QtTermTCP64` |
| Version string | **0.0.0.81** |
| Arch | **x86-64** |
| How it reaches LinBPQ | Host tabs → **`127.0.0.1:8011`** with USER (FBB-style host session) |
| OptiPlex LinBPQ mapping | Telnet driver **`FBBPORT=8011`** (also has `TCPPORT=8023` on that desk station — **not** what we want on the portable Pi) |

Official docs: https://www.cantab.net/users/john.wiseman/Documents/QtTermTCP.html  
Pi 64-bit binary: https://www.cantab.net/users/john.wiseman/Downloads/Beta/piQtTermTCP64

G8BPQ: QtTermTCP talks to BPQ’s Telnet server in **FBB mode**, so LinBPQ needs an **`FBBPORT`**. You can **omit `TCPPORT`** if you do not want classic interactive telnet.

---

## Does it run on a Pi 3B+ 64-bit headless?

| Program | Official Pi 64-bit build? | Headless notes |
|---------|---------------------------|----------------|
| **QtSoundModem** | Yes — `piQtSoundModem64` | **`nogui`** mode exists; still needs Qt5 + audio libs. Pi 3 ALSA quirks noted in community wrappers (`aoss`). **Untested** here on Ernie’s Pi / nG bridge. |
| **QtTermTCP** | Yes — `piQtTermTCP64` | GUI app (Qt5). On a **headless** Pi: needs Xvfb/noVNC, **or** run QtTermTCP on another box (OptiPlex/Mac) aimed at the Pi’s FBBPORT over hotspot/LAN. Pi 3B+ 1 GB is tight if stacked with LinBPQ + modem + digi stack. |

Do **not** copy the OptiPlex x86-64 binaries onto the Pi.

---

## Connecting QtTermTCP without classic telnet

**Ernie’s answer:** enable **`FBBPORT=8011`**, **no `TCPPORT`**, firewall allow only the Pi itself + hotspot + home Wi‑Fi (`scripts/install-firewall.sh`).

QtTermTCP runs **on the Pi** under Xvfb; view with **noVNC** from the iPhone (`scripts/start-qttermtcp.sh` / admin button).

---

## Is QtTermTCP the one terminal for all packet modems?

**Yes — via LinBPQ Host/FBB**, if LinBPQ has ports for each modem family and only one modem is TX-active:

```
QtTermTCP ──FBBPORT──► LinBPQ ──► Port 1 KISS (QtSoundModem OR Direwolf)
                              └─► Port 3 VARA (mercury OR opennmsmodem)
```

`select-modem.sh` / interlock picks **one** radio modem; QtTermTCP still talks to the **same** LinBPQ Host session, then uses node commands / `ATTACH` as needed (VARA port 3).

QtTermTCP can also speak **KISS / AGW / VARA** directly to a modem; that is optional. Digi GUIs (WSJT-X / fldigi / JS8Call) are **not** QtTermTCP sessions — separate on-demand apps under `tx-guard.sh`.

---

## Package defaults from this research

- Modem id **`qtsoundmodem`** = preferred AX.25 300 soft TNC (alongside Direwolf).  
- Install from G8BPQ **`piQtSoundModem64`** / **`piQtTermTCP64`** (consume upstream; no OptiPlex binary copy).  
- QtTermTCP: **on-demand** (like digi GUIs) unless Ernie later asks for boot — it is a GUI operator tool, not required for RF BBS service.
