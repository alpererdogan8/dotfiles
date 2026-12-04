#!/usr/bin/env bash
# Waybar custom clock: shows the focused window title for TIMEOUT seconds
# after a focus/title change, otherwise the date and time.
# Event-driven: no polling and no shared cache file, so every bar can run
# its own independent instance.

TIMEOUT=3   # Window title display duration (seconds)
export LC_ALL=en_US.UTF-8

# Window events carry .container.name; workspace events do not (empty line).
JQ_FILTER='
  select(.change == "focus" or .change == "title" or .change == "new")
  | (.container.name // "")
  | if . == "" then "" else {text: .[0:40], tooltip: ("Now: " + .)} | tojson end'

print_clock() {
  local text tip
  printf -v text '%(%d %B %Y - %H:%M)T' -1
  printf -v tip '%(%H:%M)T\\n%(%A, %d %B %Y)T' -1 -1
  printf '{"text": "%s", "tooltip": "%s"}\n' "$text" "$tip"
}

# Seconds until the next minute boundary (the clock shows no seconds).
secs_to_minute() {
  local s
  printf -v s '%(%S)T' -1
  echo $(( 60 - 10#$s ))
}

# Workspace switch: query the focused window from the tree.
focused_title_json() {
  swaymsg -t get_tree 2>/dev/null | jq -c 'first(recurse(.nodes[]?, .floating_nodes[]?)
    | select(.focused == true and .type == "con") | .name // empty)
    | {text: .[0:40], tooltip: ("Now: " + .)}' 2>/dev/null
}

cleanup() {
  trap - EXIT TERM INT
  if [[ -n ${EV_PID:-} ]]; then
    pkill -P "$EV_PID" 2>/dev/null
    kill "$EV_PID" 2>/dev/null
  fi
  exit 0
}
trap cleanup EXIT TERM INT

coproc EV { swaymsg -t subscribe -m '["window","workspace"]' 2>/dev/null | jq --unbuffered -r "$JQ_FILTER" 2>/dev/null; }
exec {ev_fd}<&"${EV[0]}"

print_clock
showing_title=0
while true; do
  if (( showing_title )); then t=$TIMEOUT; else t=$(secs_to_minute); fi
  if read -r -t "$t" line <&"$ev_fd"; then
    [[ -z $line ]] && line=$(focused_title_json)
    if [[ -n $line ]]; then
      printf '%s\n' "$line"
      showing_title=1
    fi
  else
    if (( $? > 128 )); then
      # Timeout: fall back to the clock.
      print_clock
      showing_title=0
    else
      break   # EOF: the sway event stream is gone.
    fi
  fi
done

# Event stream ended (e.g. sway IPC unavailable): keep the clock alive.
while true; do
  print_clock
  sleep "$(secs_to_minute)"
done
