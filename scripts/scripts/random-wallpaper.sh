#!/usr/bin/env bash
set -Eeuo pipefail

wallpaper_path="$HOME/Pictures/wallpapers"
wallpapers_folder="$wallpaper_path/others"
current_wallpaper="$(readlink -f -- "$wallpaper_path/wallpaper" 2>/dev/null || true)"

shopt -s nullglob
wallpaper_files=("$wallpapers_folder"/*)
wallpaper_candidates=()

for wallpaper in "${wallpaper_files[@]}"; do
  [[ -f "$wallpaper" ]] || continue
  if [[ "$(readlink -f -- "$wallpaper")" != "$current_wallpaper" ]]; then
    wallpaper_candidates+=("$wallpaper")
  fi
done

if (("${#wallpaper_files[@]}" == 0)); then
  echo "No wallpapers found in $wallpapers_folder" >&2
  exit 1
fi

# Reuse the only wallpaper when there is no alternative.
if (("${#wallpaper_candidates[@]}" == 0)); then
  for wallpaper in "${wallpaper_files[@]}"; do
    [[ -f "$wallpaper" ]] && wallpaper_candidates+=("$wallpaper")
  done
fi

if (("${#wallpaper_candidates[@]}" == 0)); then
  echo "No regular wallpaper files found in $wallpapers_folder" >&2
  exit 1
fi

selected_wallpaper="${wallpaper_candidates[RANDOM % ${#wallpaper_candidates[@]}]}"
ln -sfn -- "$selected_wallpaper" "$wallpaper_path/wallpaper"
wall-change "$wallpaper_path/wallpaper" &
