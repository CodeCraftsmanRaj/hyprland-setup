#!/usr/bin/env bash
#
# gamemode — toggle animations, blur, shadows & gaps off/on for max gaming FPS
#
set -euo pipefail

enabled="$(hyprctl getoption animations:enabled -j | jq -r 'if has("bool") then .bool else .int == 1 end')"

if [ "$enabled" = "true" ]; then
    hyprctl eval 'hl.config({
        animations = { enabled = false },
        general    = { gaps_in = 0, gaps_out = 0, border_size = 1 },
        decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false },
                       active_opacity = 1.0, inactive_opacity = 1.0 },
    })' >/dev/null
    notify-send -u low "Game Mode ON" "Blur, animations & gaps disabled for max FPS"
else
    hyprctl reload >/dev/null
    notify-send -u low "Game Mode OFF" "Your theme and glass mode are restored"
fi
