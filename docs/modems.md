# Multi-modem research (one at a time)

Ernie’s headless Pi 3B+ (1 GB) runs **exactly one** of these modems at a time, all feeding **one LinBPQ**. Desk research only — **not tested** on his Pi or (tr)uSDX nG 0.256.

Constraint: consume upstream as software only; no edits/PRs. Do not touch closed local workstreams (`xara`, `bpq-portal`, `modem73*`, `kg9ni-switch`, Data2G trees).

**Removed from this station (Ernie 2026-12-08):** Data2G, xara.

---

## Modems in scope

| Id | Upstream | LinBPQ attachment | Ernie settings |
|----|----------|-------------------|----------------|
| `qtsoundmodem` | G8BPQ **QtSoundModem** (UZ7HO SoundModem port) | KISS TCP `127.0.0.1:8001` | AX.25 **300 baud** HF (preferred pairing with QtTermTCP) |
| `direwolf` | Direwolf | Same KISS `:8001` | AX.25 **300 baud** alternate |
| `mercury` | https://github.com/Rhizomatica/mercury | `DRIVER=VARA` `ADDR 127.0.0.1 8300` | **`RETRIES=20`** |
| `opennmsmodem` | https://gitlab.com/nmsgroup/opennmsmodem | Same `DRIVER=VARA` | **`--retries 20 --registered`** (build `-DOPENNMSMODEM_REGISTERED=ON`) |

OptiPlex inspection (read-only): HF QtSoundModem64 **0.0.0.76**, `ModemType1=0` = AFSK 300; details in `docs/qtsoundmodem-qttermtcp.md`. Use **`piQtSoundModem64`** on the Pi — do not copy x86-64 desk binaries.

Switch: `scripts/select-modem.sh <id>` (flock + stop digi apps + stop-others). VARA port uses **`INTERLOCK=1`**; KISS port 1 does not (Pi-proven).

**Also in the TX interlock:** WSJT-X / fldigi / JS8Call-improved (on-demand via `scripts/tx-guard.sh` — **never** at boot). **QtTermTCP** is the Host/FBB terminal for all packet modems via LinBPQ (needs optional `FBBPORT` — OPEN).

---

## Terminal for all packet modems (one at a time)

**QtTermTCP** (preferred, matches OptiPlex) → LinBPQ **FBBPORT** (proposed `8011`, no `TCPPORT`) → node/BBS; then radio via whichever modem is selected. See `docs/qtsoundmodem-qttermtcp.md`.

**LinBPQ web Terminal** (Safari) always available without FBBPORT:

- AX.25 (QtSoundModem / Direwolf): radio port 1.
- mercury / opennmsmodem: `ATTACH 3` then `C <call>`.

---

## opennmsmodem: registered + retries (from project docs)

Upstream README (mirrored docs):

- `--retries N` — connect attempts, 1–255 (defaults 15 HF / 10 FM).
- Runtime TNC: `RETRIES n` (0–255).
- `--registered` — full speed levels; **only when the binary was built with** `OPENNMSMODEM_REGISTERED=ON`. Without that CMake option the flag is not available / registered speeds stay capped (HF ~level 4).
- Project notes that enabling registered behaviour is the operator’s responsibility vs software they interoperate with.

**OPEN:** confirm Ernie’s Pi build uses `-DOPENNMSMODEM_REGISTERED=ON` so `--registered` works. Do not invent a workaround.

This package’s example args: `--call KG9NI-6 --hf 2300 --retries 20 --registered` plus LinBPQ `RETRIES=20`.

---

## mercury: retries=20

Mercury TNC docs: `RETRIES 20` sets CALL/ACCEPT retry budget; also accepts BPQ’s `RETRIES=20` form (applied in mercury ≥1.9.23; older builds answered `WRONG`).  
LinBPQ VARA port CONFIG includes `RETRIES=20` so attaches/connects send it. Prefer a **current** mercury build on the Pi.

---

## Pi 3B+ / aarch64 (uncertain)

| Modem | aarch64 | Fit notes |
|-------|---------|-----------|
| Direwolf | Source build | Light for MODEM 300 — **likely OK**, untested |
| opennmsmodem | Pi-oriented C11/NEON | Plausible; measure RSS/CPU |
| mercury | arm64 packages / build | Uncertain on 1 GB with bridge+LinBPQ |

---

## Radio path (see also research-notes § CAT / nG)

```
(tr)uSDX nG 0.256 USB ──► CAT-audio bridge ──► virtual audio + virtual CAT
                              ▲
     only ONE of: QtSoundModem | Direwolf | mercury | opennmsmodem
                              │
                           LinBPQ ◄── QtTermTCP (optional FBBPORT) / web Terminal
```
