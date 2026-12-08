#!/usr/bin/env bash
# Safe KEY=value loader for config/secrets.env (and similar).
#
# Why not plain `source`?
#   HOTSPOT_SSID=Ernie iPhone 17   → bash runs "iPhone" as a command.
# Always quote values in the file; this loader also tolerates unquoted
# spaces by assigning everything after the first '=' (no shell eval).
#
# Usage (from any script):
#   # shellcheck source=lib/load-secrets.sh
#   source "$ROOT/scripts/lib/load-secrets.sh"
#   load_secrets "$ROOT/config/secrets.env"   # exports vars; exit 1 on hard errors
#
# Never prints secret values.

load_secrets() {
  local file="${1:-}"
  local line key val

  if [[ -z "$file" ]]; then
    echo "load_secrets: missing file path" >&2
    return 1
  fi
  if [[ ! -f "$file" ]]; then
    echo "load_secrets: file not found: $file" >&2
    return 1
  fi

  while IFS= read -r line || [[ -n "$line" ]]; do
    # trim leading/trailing whitespace
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -z "$line" || "$line" == \#* ]] && continue
    [[ "$line" != *=* ]] && continue

    key="${line%%=*}"
    val="${line#*=}"
    key="${key%"${key##*[![:space:]]}"}"
    key="${key#"${key%%[![:space:]]*}"}"

    # Only accept simple shell identifiers
    if [[ ! "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
      echo "load_secrets: skip invalid key in $(basename "$file")" >&2
      continue
    fi

    # Strip one layer of matching quotes (double or single)
    if [[ "$val" == \"*\" && "$val" == *\" ]]; then
      val="${val#\"}"
      val="${val%\"}"
    elif [[ "$val" == \'*\' && "$val" == *\' ]]; then
      val="${val#\'}"
      val="${val%\'}"
    fi

    printf -v "$key" '%s' "$val"
    export "$key"
  done <"$file"
  return 0
}
