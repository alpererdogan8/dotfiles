#!/usr/bin/env bash
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/waybar-launch.lock"
if command -v flock >/dev/null 2>&1; then
    exec 9>"$LOCK_FILE"
    flock -n 9 || exit 0
fi

W="$HOME/.config/waybar"
S="$W/style.css"
TEMPLATE="$W/config.jsonc"
GENERATED="${XDG_RUNTIME_DIR:-/tmp}/waybar-config.jsonc"
ASSIGN="$HOME/.config/sway/scripts/kanshi-workspace-assign"
SUB_PID_FILE="${XDG_RUNTIME_DIR:-/tmp}/waybar-launch.sub.pid"

# A crashed previous cycle leaves the lock held by orphaned children
# (waybar / event subscriber / clock tree inherit fd 9). Clear only our own
# artifacts here (including our recorded subscriber PID) so every launcher
# start can always take the lock without disturbing unrelated subscribers.
pkill -x waybar 2>/dev/null
pkill -f "waybar/scripts/clock_focus_sway.sh" 2>/dev/null
pkill -f "waybar/scripts/metrics-status.sh" 2>/dev/null
if [[ -r $SUB_PID_FILE ]]; then
    old_sub=$(<"$SUB_PID_FILE")
    if [[ $old_sub =~ ^[0-9]+$ ]] \
       && [[ $(tr '\0' ' ' < "/proc/$old_sub/cmdline" 2>/dev/null) == "swaymsg -t subscribe -m "* ]]; then
        kill "$old_sub" 2>/dev/null
    fi
    rm -f "$SUB_PID_FILE"
fi
sleep 0.3

# Wayland-only session: pin GTK to the wayland backend so a stale
# DISPLAY in the spawning environment (e.g. waybar restarts launched
# from other shells) can never make the bar die on "cannot open :0".
export GDK_BACKEND=wayland

read_state() {
    PROFILE=$(kanshictl status 2>/dev/null | awk '/Current profile:/ {print $3}')
    OUTPUTS_JSON=$(swaymsg -t get_outputs 2>/dev/null)
}

# Wait until the output layout stops changing (kanshi applies a profile in
# several steps, plus its subpixel execs). Polls every 0.1 s, at most ~1 s.
outputs_key() { jq -c '[.[] | {name, active, rect, scale, transform}]' <<<"$1" 2>/dev/null; }
wait_outputs_settled() {
    local prev cur i
    OUTPUTS_JSON=$(swaymsg -t get_outputs 2>/dev/null)
    prev=$(outputs_key "$OUTPUTS_JSON")
    for i in 1 2 3 4 5 6 7 8 9 10; do
        sleep 0.1
        OUTPUTS_JSON=$(swaymsg -t get_outputs 2>/dev/null)
        cur=$(outputs_key "$OUTPUTS_JSON")
        [[ $cur == "$prev" ]] && break
        prev=$cur
    done
}

assign_workspaces() {
    [[ -x "$ASSIGN" ]] || return 0
    case "$PROFILE" in
        extend|extended|mirror|laptop) "$ASSIGN" "$PROFILE" >/dev/null 2>&1 || true ;;
    esac
}

# Build "persistent-workspaces" from the active outputs, independent of
# kanshi profile names:
#   internal (eDP*) + external -> 1-5 on the external, 6-10 on the internal
#   mirror (both at the same position) -> 1-10 on the external only
#   a single active output     -> 1-10 on that output
persistent_json() {
    jq -c '
      [ .[] | select(.active) ] as $act
      | ($act | map(select(.name | test("^eDP"))) | first) as $int
      | ($act | map(select(.name | test("^eDP") | not)) | first) as $ext
      | ($int and $ext and $int.rect.x == $ext.rect.x and $int.rect.y == $ext.rect.y) as $mirror
      | if $int and $ext and ($mirror | not) then
          reduce range(1; 11) as $i ({}; .["\($i)"] = [if $i <= 5 then $ext.name else $int.name end])
        elif ($ext // $int) then
          ($ext // $int).name as $o | reduce range(1; 11) as $i ({}; .["\($i)"] = [$o])
        else {} end' <<<"$OUTPUTS_JSON" 2>/dev/null
}

# In mirror mode print the external output name (the bar is then limited to it,
# since eDP only shows a scaled copy of the external screen); otherwise nothing.
mirror_output() {
    jq -r '
      [ .[] | select(.active) ] as $act
      | ($act | map(select(.name | test("^eDP"))) | first) as $int
      | ($act | map(select(.name | test("^eDP") | not)) | first) as $ext
      | if $int and $ext and $int.rect.x == $ext.rect.x and $int.rect.y == $ext.rect.y
        then $ext.name else empty end' <<<"$OUTPUTS_JSON" 2>/dev/null
}

# Render the template into $1; return 1 if the output is empty.
render_config() {
    local dest="$1" persist mirror output_line=""
    persist=$(persistent_json)
    [[ -n $persist ]] || persist='{}'
    mirror=$(mirror_output)
    [[ -n $mirror ]] && output_line="\"output\": [\"$mirror\"],"
    sed \
        -e "s|^\([[:space:]]*\)// @output@.*\$|\1${output_line}|" \
        -e "s|^\([[:space:]]*\)\"persistent-workspaces\": {},[[:space:]]*// @persistent-workspaces@.*\$|\1\"persistent-workspaces\": ${persist},|" \
        "$TEMPLATE" > "$dest" 2>/dev/null
    [[ -s $dest ]]
}

# Start a fresh waybar on $GENERATED (fallback path when reload is impossible).
start_waybar() {
    local i
    pkill -x waybar 2>/dev/null
    # Bar başlamadan önce eski saat-dinleyicilerini düşür; crash orphan
    # bırakmasın. pkill kendini eşleştirmez, güvenli.
    pkill -f "waybar/scripts/clock_focus_sway.sh" 2>/dev/null
    pkill -f "waybar/scripts/metrics-status.sh" 2>/dev/null
    # Wait for the old instance to exit instead of a fixed sleep (max ~2 s).
    for i in {1..40}; do pgrep -x waybar >/dev/null || break; sleep 0.05; done
    waybar -c "$GENERATED" -s "$S" 9>&- &
}

# Regenerate the config and apply it with the cheapest possible action:
#   unchanged config      -> nothing (DPMS, subpixel and similar events)
#   waybar running        -> atomic replace + SIGUSR2 (in-place reload)
#   waybar not running    -> start it
# A reload that kills waybar is caught by a delayed check that restarts it.
apply_config() {
    local new="$GENERATED.new"
    if ! render_config "$new"; then
        rm -f "$new"; cp "$TEMPLATE" "$GENERATED"; start_waybar; return
    fi
    if pgrep -x waybar >/dev/null; then
        if cmp -s "$new" "$GENERATED"; then rm -f "$new"; return; fi
        mv -f "$new" "$GENERATED"
        pkill -USR2 -x waybar
        ( sleep 1.5; pgrep -x waybar >/dev/null || start_waybar ) &
    else
        mv -f "$new" "$GENERATED"
        start_waybar
    fi
}

read_state
assign_workspaces &
render_config "$GENERATED" || cp "$TEMPLATE" "$GENERATED"
start_waybar

WAYBAR_DEBOUNCE="${WAYBAR_DEBOUNCE:-0.3}"
restart_pid=""

schedule_restart() {
    if [[ -n "$restart_pid" ]]; then
        kill "$restart_pid" 2>/dev/null || true
    fi
    (
        sleep "$WAYBAR_DEBOUNCE"
        wait_outputs_settled
        PROFILE=$(kanshictl status 2>/dev/null | awk '/Current profile:/ {print $3}')
        assign_workspaces &
        apply_config
    ) &
    restart_pid=$!
}

# Reload on output changes to handle hotplugging. Process substitution lets us
# record the subscriber PID so the next launcher kills only this process.
exec 3< <(exec swaymsg -t subscribe -m '["output"]' 9>&- 2>/dev/null)
echo "$!" > "$SUB_PID_FILE"
while read -r _ <&3; do
    schedule_restart
done
