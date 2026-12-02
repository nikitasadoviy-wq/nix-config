#!/usr/bin/env bash

# based on https://github.com/ash-17/omarchy-external-monitor/tree/d06a323e7fb39d73be3955b94305830bfdc4a74a

restart-apps() {
    # Restart wallpaper
    pkill .awww-daemon-wr 2>/dev/null
    init-wallpaper &

    # Restart Waybar
    pkill .waybar-wrapped 2>/dev/null
    waybar &

    # Restart SwayOSD (it can fail after a monitor change)
    pkill .swayosd-server 2>/dev/null
    swayosd-server &
}

get-internal-monitor() {
    hyprctl monitors all -j |
        jq -r '[.[] | select(.name | test("^(eDP|LVDS|DSI)-")) | .name] | first // empty'
}

handle-monitor-state() {
    local internal_monitor active_external internal_active

    internal_monitor="$(get-internal-monitor)"

    if [[ -z "$internal_monitor" ]]; then
        echo "No internal laptop display was reported by Hyprland; skipping display switching."
        return 0
    fi

    active_external="$(
        hyprctl monitors -j |
            jq -r --arg internal "$internal_monitor" '.[] | select(.name != $internal) | .name' |
            head -n 1
    )"

    internal_active="$(
        hyprctl monitors -j |
            jq -e --arg internal "$internal_monitor" 'any(.[]; .name == $internal)' >/dev/null
    )"

    if [[ -n "$active_external" ]]; then
        # Prefer the external display while one is active.
        if [[ "$internal_active" == "true" ]]; then
            hyprctl keyword monitor "$internal_monitor,disable"
        fi
    else
        # Restore the laptop panel when no external display is active.
        hyprctl keyword monitor "$internal_monitor,preferred,auto,1"
    fi
}

# --- Startup check ---
sleep 1
handle-monitor-state
restart-apps

# --- Hyprland event listener ---
socat -U - UNIX-CONNECT:"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" |
    while read -r line; do
        # React to any monitor hotplug event, regardless of connector naming.
        if echo "$line" | grep -qE 'monitor(added|removed)>>|configreloaded'; then
            handle-monitor-state
            restart-apps
        fi
    done
