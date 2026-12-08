#!/usr/bin/env bash
# Print station status as key=value lines (admin server parses this).
# Never prints secret values. NOT TESTED on Ernie's Pi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_DIR="${STATE_DIR:-$HOME/station-state}"
DEFAULT_MODEM_FILE="${STATE_DIR}/default-modem"

is_en() {
  local s
  s="$(systemctl is-enabled "$1" 2>/dev/null || true)"
  case "$s" in
    enabled|disabled|static|masked|alias|indirect|generated|transient) echo "$s" ;;
    *) echo missing ;;
  esac
}
is_ac() {
  local s
  s="$(systemctl is-active "$1" 2>/dev/null || true)"
  case "$s" in
    active|inactive|activating|deactivating|failed) echo "$s" ;;
    *) echo unknown ;;
  esac
}

echo "operating_mode=$(cat "$STATE_DIR/operating-mode" 2>/dev/null || echo unknown)"
echo "active_modem=$(cat "$STATE_DIR/active-modem" 2>/dev/null || echo none)"
echo "active_digi=$(cat "$STATE_DIR/active-digi" 2>/dev/null || echo none)"
echo "tx_holder=$(cat "$STATE_DIR/tx-holder" 2>/dev/null || echo none)"
echo "default_modem=$(cat "$DEFAULT_MODEM_FILE" 2>/dev/null || echo none)"

echo "bridge_enabled=$(is_en station-cat-bridge.service)"
echo "bridge_active=$(is_ac station-cat-bridge.service)"
echo "rigctld_enabled=$(is_en station-rigctld.service)"
echo "rigctld_active=$(is_ac station-rigctld.service)"
echo "linbpq_enabled=$(is_en station-linbpq.service)"
echo "linbpq_active=$(is_ac station-linbpq.service)"
echo "modem_unit_enabled=$(is_en station-default-modem.service)"
echo "modem_unit_active=$(is_ac station-default-modem.service)"
echo "admin_enabled=$(is_en station-admin.service)"
echo "admin_active=$(is_ac station-admin.service)"

if pgrep -f '[l]inbpq' >/dev/null 2>&1; then echo "linbpq_proc=yes"; else echo "linbpq_proc=no"; fi
if pgrep -f '[X]vfb' >/dev/null 2>&1; then echo "xvfb=yes"; else echo "xvfb=no"; fi
if pgrep -f '[w]ebsockify' >/dev/null 2>&1 || pgrep -f '[n]ovnc' >/dev/null 2>&1; then
  echo "novnc=yes"
else
  echo "novnc=no"
fi

echo "bpq_base=${BPQ_WEB_BASE:-http://127.0.0.1:8080}"
echo "novnc_url=${NOVNC_URL:-http://127.0.0.1:6080/vnc.html}"
echo "package_root=$ROOT"
