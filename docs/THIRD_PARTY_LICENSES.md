# Third-party licences (shareable image)

This image bundles or downloads software from other authors. They owe us
nothing; no attribution is required for *our* packaging notes. You must
still follow **their** licence terms when you redistribute.

| Component | Upstream | Licence (as checked 2026-12-08) | In image? |
|-----------|----------|----------------------------------|-----------|
| LinBPQ (`pilinbpq`) | G8BPQ / cantab.net + [g8bpq/linbpq](https://github.com/g8bpq/linbpq) | **GPL-3.0-or-later** (source headers) | Yes — binary + link to source; offer source on request |
| QtSoundModem (`piQtSoundModem64`) | G8BPQ / UZ7HO lineage | Treat as **GPL-3+** (same family as LinBPQ / community provenance notes) | Yes — binary + source URL; if unsure, first-boot can re-download |
| Direwolf | [wb2osz/direwolf](https://github.com/wb2osz/direwolf) | **GPL-2.0** | Prefer apt or build-from-source in image build; ship corresponding source offer |
| W5PL-truSDX-Driver | [jwheeler188/W5PL-truSDX-Driver](https://github.com/jwheeler188/W5PL-truSDX-Driver) | **GPL-3.0** | Clone into image **or** first-boot `git clone` (default: clone during image build) |
| Mercury | [Rhizomatica/mercury](https://github.com/Rhizomatica/mercury) | **GPL-3.0** | Build during image build when feasible; else first-boot build |
| openNMSmodem | [gitlab.com/nmsgroup/opennmsmodem](https://gitlab.com/nmsgroup/opennmsmodem) | **No LICENSE file found at repo root (404)** | **Do not ship binary blindly** — first-boot / first-use **download & build** from GitLab; document licence when upstream adds one |
| hamlib (`rigctld`) | distro `libhamlib-utils` | Distro packaging (typically LGPL/GPL mix) | Via apt |
| Raspberry Pi OS | Raspberry Pi Ltd / Debian | Their image terms | Base of the build |

## Policy for this project

1. Prefer **reproducible download/build** from stock Lite over cloning a personal SD.  
2. Ship GPL binaries only with this notice and upstream source links.  
3. **openNMSmodem:** install script runs on first configured boot (or operator demand), not pre-baked, until a clear licence file exists upstream.  
4. Do **not** publish the `.img` until Ernie explicitly asks; this doc is preparation only.

## Source pointers (operators)

- LinBPQ / QtSoundModem: https://www.cantab.net/users/john.wiseman/Downloads/Beta/ and https://github.com/g8bpq/linbpq / https://github.com/g8bpq/QtSoundModem  
- Direwolf: https://github.com/wb2osz/direwolf  
- W5PL: https://github.com/jwheeler188/W5PL-truSDX-Driver  
- Mercury: https://github.com/Rhizomatica/mercury  
- openNMSmodem: https://gitlab.com/nmsgroup/opennmsmodem  
