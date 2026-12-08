#!/usr/bin/env bash
# Restart = re-enter Packet suite mode (boot mode). Never starts digi apps.
# NOT TESTED on Ernie's Pi.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "$ROOT/scripts/station-mode.sh" packet
