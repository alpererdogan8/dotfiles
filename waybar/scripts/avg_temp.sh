#!/usr/bin/env bash

CRIT=85
sum=0
count=0
tooltip=""

for hwmon in /sys/class/hwmon/hwmon*; do
  [[ -r "$hwmon/name" ]] || continue
  read -r chip <"$hwmon/name"

  for label_file in "$hwmon"/temp*_label; do
    [[ -r "$label_file" ]] || continue
    read -r name <"$label_file"
    case "$chip:$name" in
      coretemp:Core*|k10temp:Tctl|k10temp:Tdie|zenpower:Tctl|zenpower:Tdie)
        input_file="${label_file%_label}_input"
        if [[ -r "$input_file" ]]; then
          read -r raw_val <"$input_file"
          if [[ "$raw_val" =~ ^-?[0-9]+$ ]]; then
            val=$((raw_val / 1000))
            sum=$((sum + val))
            count=$((count + 1))
            tooltip+="${name}: ${val}°C\\n"
          fi
        fi
        ;;
    esac
  done

  if (( count > 0 )); then
    break
  fi
done

if (( count > 0 )); then
  avg=$((sum / count))
  tooltip=${tooltip%??}
  if (( avg >= CRIT )); then
    class="critical"
  else
    class="normal"
  fi
  printf '{"text": " %d°C", "tooltip": "%s", "class": "%s"}\n' "$avg" "$tooltip" "$class"
else
  printf '{"text": "N/A", "tooltip": "Core sensor files not found."}\n'
fi
