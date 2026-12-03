#!/usr/bin/env bash
# EAC Profile Guard
# Watches for processes that have an Easy Anti-Cheat userspace library mapped.
# On a Zen kernel, it terminates only the matching game process.
set -Eeuo pipefail

POLL_INTERVAL="${EAC_GUARD_INTERVAL:-2}"
TERM_TIMEOUT="${EAC_GUARD_TERM_TIMEOUT:-3}"
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: eac-profile-guard.sh [--dry-run] [--help]

On a Zen kernel, watch for running processes with an Easy Anti-Cheat
userspace library mapped and stop those game processes. On a non-Zen
kernel, exit without doing anything.

Environment:
  EAC_GUARD_INTERVAL       Poll interval in seconds (default: 2)
  EAC_GUARD_TERM_TIMEOUT  Seconds before SIGKILL (default: 3)

This detects EAC processes only when an EAC library is mapped in the game
process. EAC Linux v2 may use a separate service and may not expose this
marker in the game process; that case needs a game-specific process rule.
EOF
}

while (($#)); do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

kernel_release="$(uname -r)"
if [[ "$kernel_release" != *zen* ]]; then
  echo "EAC Profile Guard: standard kernel detected ($kernel_release); no action needed."
  exit 0
fi

if ! [[ "$POLL_INTERVAL" =~ ^[1-9][0-9]*$ && "$TERM_TIMEOUT" =~ ^[1-9][0-9]*$ ]]; then
  echo "EAC Profile Guard: interval values must be positive integers." >&2
  exit 2
fi

echo "EAC Profile Guard: Zen kernel detected ($kernel_release). Watching for EAC games..."

declare -A handled=()

notify_user() {
  local message="$1"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send --urgency=critical "EAC Profile Guard" "$message" >/dev/null 2>&1 || true
  fi
  printf '%s\n' "$message" >&2
}

has_eac_mapping() {
  local pid="$1"
  [[ -r "/proc/$pid/maps" ]] || return 1
  grep -Eiq '(^|/)(easyanticheat|easyanticheat_eos|libeasyanticheat)[^/ ]*' "/proc/$pid/maps"
}

stop_game_process() {
  local pid="$1" name=""
  [[ -d "/proc/$pid" ]] || return 0
  name="$(tr -d '\0' < "/proc/$pid/comm" 2>/dev/null || printf 'unknown')"

  # Do not target this guard or obvious anti-cheat helper processes.
  [[ "$pid" != "$$" && "$pid" != "$PPID" ]] || return 0
  [[ "$name" =~ [Ee]asy[Aa]nti[Cc]heat ]] && return 0

  if [[ "${handled[$pid]+yes}" == yes ]]; then
    return 0
  fi
  handled[$pid]=1

  notify_user "EAC game process '$name' (PID $pid) detected on the Zen Daily profile. Switch to Gaming in Limine and reboot."

  if (( DRY_RUN )); then
    echo "Dry run: would send SIGTERM to PID $pid ($name)." >&2
    return 0
  fi

  kill -TERM "$pid" 2>/dev/null || return 0
  for ((i=0; i<TERM_TIMEOUT; i++)); do
    [[ -d "/proc/$pid" ]] || return 0
    sleep 1
  done
  if [[ -d "/proc/$pid" ]]; then
    kill -KILL "$pid" 2>/dev/null || true
  fi
}

while :; do
  for maps in /proc/[0-9]*/maps; do
    [[ -r "$maps" ]] || continue
    pid="${maps#/proc/}"
    pid="${pid%/maps}"
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    has_eac_mapping "$pid" || continue
    stop_game_process "$pid"
  done
  sleep "$POLL_INTERVAL"
done
