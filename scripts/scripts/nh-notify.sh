#!/usr/bin/env bash

if (($# == 0)); then
  echo "Usage: nh-notify <command> [arguments...]" >&2
  exit 2
fi

command_display="$*"
command_window_address="$(hyprctl activewindow -j | jq -r '.address')"

focus() {
  hyprctl dispatch focuswindow "address:$command_window_address" >/dev/null
}

start_time="$(date +%s)"
"$@"
exit_status=$?
end_time="$(date +%s)"
duration=$((end_time - start_time))
duration_formatted="$((duration / 60))m $(printf "%02d" $((duration % 60)))s"

active_window_address="$(hyprctl activewindow -j | jq -r '.address')"

if [[ "$active_window_address" != "$command_window_address" ]]; then
  if ((exit_status != 0)); then
    action="$(
      notify-send -u critical \
        --action="focus=focus" \
        "NixOS Flake" \
        "'$command_display' failed after $duration_formatted" 2>/dev/null
    )"
    [[ "$action" == "focus" ]] && focus
  else
    notify-send -u normal \
      "NixOS Flake" \
      "'$command_display' succeeded after $duration_formatted" 2>/dev/null
  fi
fi

exit "$exit_status"
