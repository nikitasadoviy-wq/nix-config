#!/usr/bin/env bash

# Toggle the microphone mute state.
swayosd-client --input-volume=mute-toggle

# Update the hardware microphone LED when the device is available.
if command -v brightnessctl >/dev/null 2>&1; then
  mic_status="$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -c MUTED || true)"
  brightnessctl -d platform::micmute set "$mic_status" >/dev/null 2>&1 || true
fi
