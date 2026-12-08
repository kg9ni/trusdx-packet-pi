#!/usr/bin/env bash
# Host-side checks (no Pi, no sudo required for most steps).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "== bash -n =="
bash -n scripts/firstboot-apply-station.sh
bash -n scripts/selftest-shareable.sh
python3 -m py_compile scripts/generate-station-config.py scripts/station-config-web.py

echo "== config generation =="
TMPCONF="$(mktemp)"
OUT="$(mktemp -d)"
trap 'rm -rf "$TMPCONF" "$OUT"' EXIT
cp config/station.conf.example "$TMPCONF"
# Use non-placeholder passwords for strict mode
sed -i 's/^LINUX_PASSWORD=.*/LINUX_PASSWORD=test-pass-123/' "$TMPCONF"
sed -i 's/^BPQ_WEB_PASSWORD=.*/BPQ_WEB_PASSWORD=test-web-456/' "$TMPCONF"
sed -i 's/^SYSOP_CALL=.*/SYSOP_CALL=W1AW/' "$TMPCONF"
sed -i 's/^BBS_CALL=.*/BBS_CALL=W1AW-5/' "$TMPCONF"
sed -i 's/^BBS_ALIAS=.*/BBS_ALIAS=W1AW5/' "$TMPCONF"
sed -i 's/^NODE_CALL=.*/NODE_CALL=W1AW-6/' "$TMPCONF"
sed -i 's/^NODE_ALIAS=.*/NODE_ALIAS=W1AW6/' "$TMPCONF"
sed -i 's/^LOCATOR=.*/LOCATOR=FN31pr/' "$TMPCONF"

python3 scripts/generate-station-config.py --conf "$TMPCONF" --out-dir "$OUT" --strict-passwords
grep -q 'NODECALL=W1AW-6' "$OUT/bpq32.cfg"
grep -q 'APPLICATION 1,BBS,,W1AW-5' "$OUT/bpq32.cfg"
grep -q 'FULL_CTEXT=0' "$OUT/bpq32.cfg"
grep -q 'L3TIMETOLIVE=10' "$OUT/bpq32.cfg"
! grep -q 'INTERLOCK=1' <(awk '/PORTNUM=1/,/ENDPORT/' "$OUT/bpq32.cfg")
grep -q 'SYSOPCall = "W1AW"' "$OUT/linmail.cfg"
grep -q 'H-Route = "#CITY.ST.USA.NOAM"' "$OUT/linmail.cfg"
test -f "$OUT/secrets.env"
! grep -qi 'KG9NI' "$OUT/bpq32.cfg"
! grep -qi 'KG9NI' "$OUT/linmail.cfg"

echo "== licence doc present =="
test -f docs/THIRD_PARTY_LICENSES.md
grep -q 'openNMSmodem' docs/THIRD_PARTY_LICENSES.md
grep -q 'MIT' docs/THIRD_PARTY_LICENSES.md
grep -q 'LICENSE.md' docs/THIRD_PARTY_LICENSES.md
# Must not still say we defer baking for licence uncertainty
! grep -qi 'Do not ship binary blindly' docs/THIRD_PARTY_LICENSES.md
grep -q 'install-opennmsmodem.sh' scripts/image/chroot-setup.sh
grep -q 'LICENSE.md' scripts/install-opennmsmodem.sh

echo "selftest-shareable: OK"
