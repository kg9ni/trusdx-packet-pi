# Operating modes (mutually exclusive)

| Mode | Script | Admin |
|------|--------|-------|
| Packet suite | `station-mode.sh packet` | **Packet suite** button |
| Digi WSJT-X | `station-mode.sh digi wsjtx` | **WSJT-X only** |
| Digi fldigi | `station-mode.sh digi fldigi` | **fldigi only** |
| Digi JS8Call | `station-mode.sh digi js8call` | **JS8Call only** |
| Idle | `station-mode.sh idle` | **Stop all radio apps** |

Rules:

- Never packet suite + digi together.  
- Never two digi apps together.  
- Mode switch stops the other side and frees radio audio/PTT (bridge recycle).  
- Boot = packet suite when autostart enabled.  
- QtTermTCP only inside packet suite.  
- Within packet suite, only one packet modem at a time.

See also `docs/modem-availability.md`, `docs/admin-panel.md`.
