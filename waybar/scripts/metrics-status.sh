#!/usr/bin/env bash
# Continuous Waybar JSON worker for toggleable metrics (temp, mem, cpu, vol, net).
# Sleeps with zero subprocess forks when inactive and wakes immediately on SIGUSR1.

set -uo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/waybar-metrics-toggle"
CRIT_TEMP=85
LAST_PAYLOAD="__init__"
PACTL_PID=""

exec {SLEEP_FD}<> <(:)

on_usr1() {
  printf '\n' >&"$SLEEP_FD" 2>/dev/null || true
  if [[ -n "${PACTL_PID:-}" ]]; then
    kill "$PACTL_PID" 2>/dev/null || true
  fi
}

cleanup() {
  trap - EXIT TERM INT HUP PIPE
  if [[ -n "${PACTL_PID:-}" ]]; then
    kill "$PACTL_PID" 2>/dev/null || true
  fi
  exit 0
}

trap on_usr1 USR1
trap cleanup EXIT TERM INT HUP PIPE

is_expanded() {
  [[ -r "$STATE_FILE" && "$(<"$STATE_FILE")" == "1" ]]
}

is_scope_active() {
  local scope="${1:-bar}"
  if [[ "$scope" == "drawer" ]]; then
    ! is_expanded
  else
    is_expanded
  fi
}

emit_json() {
  local payload="$1"
  if [[ "$payload" != "$LAST_PAYLOAD" ]]; then
    printf '%s\n' "$payload" || exit 0
    LAST_PAYLOAD="$payload"
  fi
}

sleep_wait() {
  local timeout="${1:-}"
  if [[ -n "$timeout" ]]; then
    read -r -t "$timeout" -u "$SLEEP_FD" || true
  else
    read -r -u "$SLEEP_FD" || true
  fi
  while read -r -t 0.001 -u "$SLEEP_FD"; do :; done
}

find_temp_sensor() {
  local candidate hwmon chip
  SENSOR_PATH=""
  shopt -s nullglob
  for candidate in /sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input; do
    if [[ -r "$candidate" ]]; then
      SENSOR_PATH="$candidate"
      break
    fi
  done

  if [[ -z "$SENSOR_PATH" ]]; then
    for hwmon in /sys/class/hwmon/hwmon*; do
      [[ -r "$hwmon/name" && -r "$hwmon/temp1_input" ]] || continue
      read -r chip < "$hwmon/name" || continue
      case "$chip" in
        coretemp|k10temp|zenpower)
          SENSOR_PATH="$hwmon/temp1_input"
          break
          ;;
      esac
    done
  fi
  shopt -u nullglob
}

loop_temp() {
  local scope="${1:-bar}"
  local interval=2
  [[ "$scope" == "drawer" ]] && interval=5
  local raw_val temp_c class

  find_temp_sensor

  while true; do
    if ! is_scope_active "$scope"; then
      emit_json '{"text":""}'
      sleep_wait
      continue
    fi

    if [[ -z "$SENSOR_PATH" || ! -r "$SENSOR_PATH" ]]; then
      find_temp_sensor
    fi

    if [[ -n "$SENSOR_PATH" ]] && read -r raw_val < "$SENSOR_PATH" && [[ "$raw_val" =~ ^-?[0-9]+$ ]]; then
      temp_c=$(( (raw_val + 500) / 1000 ))
      class="normal"
      (( temp_c >= CRIT_TEMP )) && class="critical"
      emit_json "{\"text\":\" ${temp_c}°C\",\"tooltip\":\"CPU Package: ${temp_c}°C\",\"class\":\"${class}\"}"
    else
      emit_json '{"text":""}'
    fi

    sleep_wait "$interval"
  done
}

loop_mem() {
  local scope="${1:-bar}"
  local interval=2
  [[ "$scope" == "drawer" ]] && interval=10
  local key val mem_total mem_avail used_kb pct tenths gib_int gib_dec

  while true; do
    if ! is_scope_active "$scope"; then
      emit_json '{"text":""}'
      sleep_wait
      continue
    fi

    mem_total=0
    mem_avail=0
    while IFS=': ' read -r key val _; do
      case "$key" in
        MemTotal) mem_total=$val ;;
        MemAvailable) mem_avail=$val ;;
      esac
      (( mem_total > 0 && mem_avail > 0 )) && break
    done < /proc/meminfo

    if (( mem_total > 0 )); then
      used_kb=$(( mem_total - mem_avail ))
      (( used_kb < 0 )) && used_kb=0
      pct=$(( (used_kb * 100 + mem_total / 2) / mem_total ))
      tenths=$(( (used_kb * 10 + 524288) / 1048576 ))
      gib_int=$(( tenths / 10 ))
      gib_dec=$(( tenths % 10 ))
      emit_json "{\"text\":\" ${pct}%\",\"tooltip\":\"${gib_int}.${gib_dec}GiB used\"}"
    else
      emit_json '{"text":""}'
    fi

    sleep_wait "$interval"
  done
}

read_cpu_sample() {
  local _ u n s idle iow irq sirq steal
  read -r _ u n s idle iow irq sirq steal _ < /proc/stat
  CPU_IDLE=$(( idle + iow ))
  CPU_TOTAL=$(( u + n + s + CPU_IDLE + irq + sirq + steal ))
}

loop_cpu() {
  local prev_total=0 prev_idle=0 has_prev=0 dt didle pct

  while true; do
    if ! is_expanded; then
      has_prev=0
      emit_json '{"text":""}'
      sleep_wait
      continue
    fi

    read_cpu_sample
    if (( has_prev == 0 )); then
      prev_total=$CPU_TOTAL
      prev_idle=$CPU_IDLE
      sleep_wait 0.15
      is_expanded || continue
      read_cpu_sample
      has_prev=1
    fi

    dt=$(( CPU_TOTAL - prev_total ))
    didle=$(( CPU_IDLE - prev_idle ))
    prev_total=$CPU_TOTAL
    prev_idle=$CPU_IDLE

    if (( dt > 0 )); then
      pct=$(( ((dt - didle) * 100 + dt / 2) / dt ))
      (( pct < 0 )) && pct=0
      (( pct > 100 )) && pct=100
      emit_json "{\"text\":\"${pct}%\",\"tooltip\":\"CPU: ${pct}%\"}"
    fi

    sleep_wait 2
  done
}

emit_current_vol() {
  local out pct
  out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || true)
  if [[ -z "$out" || "$out" == *"[MUTED]"* ]]; then
    emit_json '{"text":""}'
    return
  fi

  if [[ "$out" =~ ^Volume:[[:space:]]*([0-9]+)\.([0-9]{2}) ]]; then
    pct=$(( 10#${BASH_REMATCH[1]} * 100 + 10#${BASH_REMATCH[2]} ))
    emit_json "{\"text\":\"${pct}%\",\"tooltip\":\"Volume: ${pct}%\"}"
  else
    emit_json '{"text":""}'
  fi
}

loop_vol() {
  local line extra

  while true; do
    if ! is_expanded; then
      emit_json '{"text":""}'
      sleep_wait
      continue
    fi

    emit_current_vol

    if ! command -v pactl >/dev/null 2>&1; then
      sleep_wait 2
      continue
    fi

    coproc PACTL { exec env LC_ALL=C pactl subscribe 2>/dev/null; }
    if ! is_expanded; then
      if [[ -n "${PACTL_PID:-}" ]]; then
        kill "$PACTL_PID" 2>/dev/null || true
        wait "$PACTL_PID" 2>/dev/null || true
      fi
      PACTL_PID=""
      continue
    fi

    while is_expanded && read -r line <&"${PACTL[0]}"; do
      case "$line" in
        *"on sink #"*|*"on server"*)
          # Coalesce rapid key-repeat bursts over a 60ms window to avoid fork storms.
          read -r -t 0.06 -u "$SLEEP_FD" || true
          while read -r -t 0.001 extra <&"${PACTL[0]}"; do :; done
          while read -r -t 0.001 -u "$SLEEP_FD"; do :; done
          is_expanded && emit_current_vol
          ;;
      esac
    done

    if [[ -n "${PACTL_PID:-}" ]]; then
      kill "$PACTL_PID" 2>/dev/null || true
      wait "$PACTL_PID" 2>/dev/null || true
      PACTL_PID=""
    fi

    while read -r -t 0.001 -u "$SLEEP_FD"; do :; done
    if is_expanded; then
      sleep_wait 1
    fi
  done
}

loop_net() {
  local dev_path iface link_out dbm pct wifi_up found nm_out line

  while true; do
    if ! is_expanded; then
      emit_json '{"text":""}'
      sleep_wait
      continue
    fi

    wifi_up=0
    found=0
    shopt -s nullglob
    for dev_path in /sys/class/net/*; do
      [[ -d "$dev_path/wireless" || -d "$dev_path/phy80211" ]] || continue
      [[ -r "$dev_path/operstate" && "$(<"$dev_path/operstate")" == "up" ]] || continue
      wifi_up=1
      iface="${dev_path##*/}"
      link_out=$(iw dev "$iface" link 2>/dev/null || true)
      if [[ "$link_out" =~ signal:[[:space:]]*(-?[0-9]+)[[:space:]]*dBm ]]; then
        dbm="${BASH_REMATCH[1]}"
        if (( dbm > -20 )); then
          pct=100
        elif (( dbm < -90 )); then
          pct=30
        else
          pct=$(( 120 + dbm ))
        fi
        emit_json "{\"text\":\"${pct}%\",\"tooltip\":\"Wi-Fi Signal: ${pct}%\"}"
        found=1
        break
      fi
    done
    shopt -u nullglob

    if (( found == 0 && wifi_up == 1 )) && command -v nmcli >/dev/null 2>&1; then
      nm_out=$(nmcli -t -f IN-USE,SIGNAL dev wifi list --rescan no 2>/dev/null || true)
      while IFS= read -r line; do
        if [[ "$line" =~ ^\*:([0-9]+)$ ]]; then
          pct="${BASH_REMATCH[1]}"
          emit_json "{\"text\":\"${pct}%\",\"tooltip\":\"Wi-Fi Signal: ${pct}%\"}"
          found=1
          break
        fi
      done <<< "$nm_out"
    fi

    (( found == 0 )) && emit_json '{"text":""}'
    sleep_wait 3
  done
}

case "${1:-}" in
  temp) loop_temp "${2:-bar}" ;;
  mem)  loop_mem "${2:-bar}" ;;
  cpu)  loop_cpu ;;
  vol)  loop_vol ;;
  net)  loop_net ;;
  *)    emit_json '{"text":""}' ;;
esac
