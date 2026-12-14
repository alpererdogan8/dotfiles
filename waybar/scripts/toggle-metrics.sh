#!/usr/bin/env bash
# Toggle inline percentage and hardware metric visibility on the running Waybar
# instance via SIGRTMIN+8 without restarting or reloading the bar.

set -euo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/waybar-metrics-toggle"
mode="${1:-toggle}"

is_enabled() {
  [[ -r "$STATE_FILE" && "$(<"$STATE_FILE")" == "1" ]]
}

case "$mode" in
  on)
    printf '1\n' > "$STATE_FILE"
    ;;
  off)
    rm -f "$STATE_FILE"
    ;;
  toggle)
    if is_enabled; then
      rm -f "$STATE_FILE"
    else
      printf '1\n' > "$STATE_FILE"
    fi
    ;;
  *)
    printf 'usage: %s [toggle|on|off]\n' "${0##*/}" >&2
    exit 2
    ;;
esac

pkill -USR1 -f "waybar/scripts/metrics-status.sh" 2>/dev/null || true
pkill -RTMIN+8 -x waybar 2>/dev/null || true
