#!/usr/bin/env bash
set -Eeuo pipefail

config_file="$HOME/.config/hypr/hyprland.conf"

if [[ ! -r "$config_file" ]]; then
  notify-send "Keybinds" "Hyprland configuration was not found."
  exit 1
fi

mod="$(sed -nE 's/^[[:space:]]*\$mod[[:space:]]*=[[:space:]]*//p' "$config_file" | head -n 1)"
mod="${mod:-SUPER}"

keybinds="$(
  sed -nE 's/^[[:space:]]*bind[[:space:]]*=[[:space:]]*//p' "$config_file" |
    sed "s/\\\$mod/$mod/g"
)"

if [[ -z "$keybinds" ]]; then
  notify-send "Keybinds" "No bind entries were found in Hyprland configuration."
  exit 1
fi

if pgrep -x rofi >/dev/null; then
  pkill rofi
else
  rofi -dmenu -theme-str 'window {width: 50%;} listview {columns: 1;}' -p "Keybinds" <<<"$keybinds"
fi
