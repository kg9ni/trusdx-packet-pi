# systemd units

Prefer the `kg9ni5-*.service` units (Ernie’s KG9NI-5 station):

| Unit | Boot? | Notes |
|------|-------|--------|
| `kg9ni5-cat-bridge.service` | Optional autostart | W5PL `--alsa`; creates `/tmp/trusdx` + ALSA devices |
| `kg9ni5-rigctld.service` | Optional autostart | After bridge; `rigctld -m 2028 -r /tmp/trusdx -t 4532`; needs `libhamlib-utils` |
| `kg9ni5-linbpq.service` | Optional autostart | After bridge |
| `kg9ni5-default-modem.service` | Optional one modem | After **rigctld** so HAMLIB PTT is up |
| `kg9ni5-admin.service` | Optional | Safari admin `:9090` — does not start digi |

**Do not** create WantedBy units for WSJT-X, fldigi, JS8Call-improved, flrig, or QtTermTCP.

Install helper: `scripts/install-packet-units.sh`.

Legacy stubs `cat-bridge.service`, `linbpq.service`, `direwolf.service` are older drafts — prefer `kg9ni5-*`.

Toggle helpers: `scripts/set-autostart.sh`.
