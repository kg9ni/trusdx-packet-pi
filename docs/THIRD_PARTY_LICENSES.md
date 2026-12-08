# Third-party licences (shareable image)

This image bundles or downloads software from other authors. They owe us
nothing; no attribution is required for *our* packaging notes. You must
still follow **their** licence terms when you redistribute.

Verified on **2026-12-08** (Africa/Accra). openNMSmodem’s licence file is
named **`LICENSE.md`** on branch `main` (not `LICENSE`).

| Component | Upstream | Licence | In image? |
|-----------|----------|---------|-----------|
| LinBPQ (`pilinbpq`) | G8BPQ / cantab.net + [g8bpq/linbpq](https://github.com/g8bpq/linbpq) | **GPL-3.0-or-later** (source headers) | Yes — binary + link to source; offer source on request |
| QtSoundModem (`piQtSoundModem64`) | G8BPQ / UZ7HO lineage | Treat as **GPL-3+** (same family as LinBPQ / community provenance notes) | Yes — binary + source URL |
| Direwolf | [wb2osz/direwolf](https://github.com/wb2osz/direwolf) | **GPL-2.0** | Prefer apt or build-from-source; ship corresponding source offer |
| W5PL-truSDX-Driver | [jwheeler188/W5PL-truSDX-Driver](https://github.com/jwheeler188/W5PL-truSDX-Driver) | **GPL-3.0** | Clone during image build |
| Mercury | [Rhizomatica/mercury](https://github.com/Rhizomatica/mercury) | **GPL-3.0** | Build during image build when feasible |
| openNMSmodem | [gitlab.com/nmsgroup/opennmsmodem](https://gitlab.com/nmsgroup/opennmsmodem) (`main`, **`LICENSE.md`**) | **MIT** | Yes — build during image chroot like mercury; ship `LICENSE.md` under `~/modems/opennmsmodem/` |
| hamlib (`rigctld`) | distro `libhamlib-utils` | Distro packaging (typically LGPL/GPL mix) | Via apt |
| Raspberry Pi OS | Raspberry Pi Ltd / Debian | Their image terms | Base of the build |

## openNMSmodem MIT notice (from upstream `LICENSE.md`)

Copyright (c) 2026 opennms_group  
Copyright (c) 2026 x0rro (xara, on which opennmsmodem is based)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

Full file: https://gitlab.com/nmsgroup/opennmsmodem/-/blob/main/LICENSE.md

## Policy for this project

1. Prefer **reproducible download/build** from stock Lite over cloning a personal SD.  
2. Ship GPL binaries only with this notice and upstream source links.  
3. **openNMSmodem:** build in chroot with `-DOPENNMSMODEM_REGISTERED=ON`; copy upstream **`LICENSE.md`** next to the binary.  
4. Do **not** publish the `.img` until Ernie explicitly asks; this doc is preparation only.  
5. Public repo: https://github.com/kg9ni/trusdx-packet-pi

## Source pointers (operators)

- LinBPQ / QtSoundModem: https://www.cantab.net/users/john.wiseman/Downloads/Beta/ and https://github.com/g8bpq/linbpq / https://github.com/g8bpq/QtSoundModem  
- Direwolf: https://github.com/wb2osz/direwolf  
- W5PL: https://github.com/jwheeler188/W5PL-truSDX-Driver  
- Mercury: https://github.com/Rhizomatica/mercury  
- openNMSmodem: https://gitlab.com/nmsgroup/opennmsmodem  
