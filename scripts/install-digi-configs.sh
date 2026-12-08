#!/usr/bin/env bash
# Install Pi digi seed configs for user station (WSJT-X / JS8Call / flrig / fldigi).
# Does NOT install the application binaries — only prefs.
# Safe to re-run. Does not touch OptiPlex configs.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SEED="$ROOT/config/digi"
HOME_DIR="${HOME:-/home/station}"

echo "Installing digi seeds from $SEED into $HOME_DIR ..."

mkdir -p "$HOME_DIR/.config" "$HOME_DIR/.flrig" "$HOME_DIR/.fldigi"

# WSJT-X / JS8Call — only write if missing (do not clobber tuned prefs)
if [[ -f "$SEED/WSJT-X.ini.seed" ]]; then
  if [[ ! -f "$HOME_DIR/.config/WSJT-X.ini" ]]; then
    cp "$SEED/WSJT-X.ini.seed" "$HOME_DIR/.config/WSJT-X.ini"
    echo "Wrote ~/.config/WSJT-X.ini"
  else
    echo "NOTE: ~/.config/WSJT-X.ini exists — left unchanged (edit Rig/Audio to FLRig + trusdx_* if needed)"
  fi
fi
if [[ -f "$SEED/JS8Call.ini.seed" ]]; then
  if [[ ! -f "$HOME_DIR/.config/JS8Call.ini" ]]; then
    cp "$SEED/JS8Call.ini.seed" "$HOME_DIR/.config/JS8Call.ini"
    echo "Wrote ~/.config/JS8Call.ini"
  else
    echo "NOTE: ~/.config/JS8Call.ini exists — left unchanged"
  fi
fi

# flrig — install truSDX prefs as default + named profile
if [[ -f "$SEED/flrig-trusdx.prefs" ]]; then
  cp "$SEED/flrig-trusdx.prefs" "$HOME_DIR/.flrig/flrig.prefs"
  cp "$SEED/flrig-trusdx.prefs" "$HOME_DIR/.flrig/TS-480.prefs"
  echo "Wrote ~/.flrig/flrig.prefs and TS-480.prefs (serial /tmp/trusdx, xml 12345)"
fi

# fldigi — patch existing def, or leave overrides for after first launch
patch_fldigi() {
  local xml="$HOME_DIR/.fldigi/fldigi_def.xml"
  [[ -f "$xml" ]] || { echo "NOTE: no fldigi_def.xml yet — start fldigi once, then re-run this script"; return 0; }
  cp -a "$xml" "$xml.bak-before-digi-seed"
  # shell replacements for known tags
  sed -i \
    -e 's|<MYCALL>[^<]*</MYCALL>|<MYCALL>N0CALL</MYCALL>|' \
    -e 's|<MYLOC>[^<]*</MYLOC>|<MYLOC>EN52jw</MYLOC>|' \
    -e 's|<CLIENT_TO_FLRIG>[^<]*</CLIENT_TO_FLRIG>|<CLIENT_TO_FLRIG>1</CLIENT_TO_FLRIG>|' \
    -e 's|<FLRIG_IP_PORT>[^<]*</FLRIG_IP_PORT>|<FLRIG_IP_PORT>12345</FLRIG_IP_PORT>|' \
    -e 's|<PORTINDEVICE>[^<]*</PORTINDEVICE>|<PORTINDEVICE>trusdx_rx</PORTINDEVICE>|' \
    -e 's|<PORTOUTDEVICE>[^<]*</PORTOUTDEVICE>|<PORTOUTDEVICE>trusdx_tx</PORTOUTDEVICE>|' \
    -e 's|<ALERTDEVICE>[^<]*</ALERTDEVICE>|<ALERTDEVICE>trusdx_tx</ALERTDEVICE>|' \
    -e 's|<CHKUSEHAMLIBIS>[^<]*</CHKUSEHAMLIBIS>|<CHKUSEHAMLIBIS>0</CHKUSEHAMLIBIS>|' \
    "$xml"
  echo "Patched ~/.fldigi/fldigi_def.xml (backup .bak-before-digi-seed)"
}
patch_fldigi

echo
echo "Done. Apps still needed if missing:"
echo "  sudo apt-get install -y fldigi flrig wsjtx"
echo "  JS8Call-improved: build upstream; export JS8CALL_BIN=/path/to/js8call"
echo "Start digi from admin :9090 (one app). Confirm audio names match the bridge."
echo "Docs: $SEED/README.md"
