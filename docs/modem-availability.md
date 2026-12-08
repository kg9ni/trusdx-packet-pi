# Packet modems + exclusive operating modes

## Two station modes (never together)

Ernie’s Pi 3B+ (1 GB) runs **one operating mode at a time**:

| Mode | What runs | What is stopped |
|------|-----------|-----------------|
| **Packet suite** | CAT bridge + LinBPQ + **one** packet modem (+ optional QtTermTCP) | All digi apps / flrig |
| **Digi** (`wsjtx` / `fldigi` / `js8call`) | CAT bridge + **that one app** (+ flrig if wanted) | LinBPQ, all packet modems, QtTermTCP, other digi apps |

Switching modes (`scripts/station-mode.sh` / admin panel) **stops the other mode first** and recycles the CAT bridge so audio/PTT are freed cleanly.

Boot autostart = **packet suite** only (toggle in admin). Digi modes never autostart.

---

## Inside packet suite: all modems “available”

Ernie wants **QtSoundModem**, **Direwolf**, **mercury**, and **opennmsmodem** available so any can listen or TX as the contact needs — **one modem process at a time**.

### Why four modem processes cannot all listen on one radio

One USB CAT-audio stream → one virtual sound device. Listening uses that path too.

### Safe design

1. All four **installed** and ready.  
2. LinBPQ ports always defined (KISS `:8001`, VARA `:8300`).  
3. Exactly **one** packet modem owns audio (`select-modem.sh`).  
4. Boot default listener = **QtSoundModem**.  
5. Admin switches modem while staying in packet suite.  
6. Leaving for digi mode tears down the whole packet suite.

```
 mode=packet:   bridge + LinBPQ + ONE of {qtsoundmodem|direwolf|mercury|opennmsmodem} [+ QtTermTCP]
 mode=digi:*:   bridge + ONE of {wsjtx|fldigi|js8call} [+ flrig]
```

## Operator habit

- Daily: leave **Packet suite** with QtSoundModem.  
- Need ARQ: switch modem to mercury/opennmsmodem (still packet suite).  
- Need FT8/JS8/fldigi: switch **operating mode** to that digi app only — LinBPQ stops.  
- Done with digi: tap **Packet suite** again.
