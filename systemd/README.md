# systemd units (shareable)

| Unit | Role |
|------|------|
| `station-cat-bridge.service` | W5PL `--alsa` |
| `station-rigctld.service` | hamlib CAT PTT |
| `station-linbpq.service` | LinBPQ |
| `station-default-modem.service` | One packet modem |
| `station-admin.service` | Optional admin UI |
| `station-firstboot.service` | Apply `station.conf` once |
| `station-config-web.service` | First-boot form `:9091` |

Digi apps / QtTermTCP: never WantedBy at boot.
