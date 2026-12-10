#!/usr/bin/env bash
set -euo pipefail

host="${HOST:-recipe-monster.local}"
suffix="${HTTPS_PORT:+:$HTTPS_PORT}"
ts_port="${TAILSCALE_PORT:-8444}"

urls=()

status=$(tailscale serve status --json 2>/dev/null || true)
ts_name=$(printf '%s' "$status" | tr -d '\n' | grep -o "\"[^\"/ ]*:$ts_port\":" | head -n 1 | sed 's/^"//; s/":$//' || true)
[ -n "$ts_name" ] && urls+=("https://$ts_name")

lan_ip=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || true)
[ -n "$lan_ip" ] && urls+=("https://$lan_ip$suffix")

urls+=("https://$host$suffix")

(IFS=,; echo "${urls[*]}")
