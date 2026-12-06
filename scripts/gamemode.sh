#!/usr/bin/env bash
#
# gamemode — toggle animations, blur, shadows & gaps off/on for max gaming FPS
#
set -euo pipefail

ANIM_STATE="$(hyprctl getoption animations:enabled -j | jq -r '.int')"

if [ "$ANIM_STATE" = "1" ]; then
    hyprctl --batch "\
        keyword animations:enabled 0;\
        keyword decoration:shadow:enabled 0;\
        keyword decoration:blur:enabled 0;\
        keyword general:gaps_in 0;\
        keyword general:gaps_out 0;\
        keyword general:border_size 1;\
        keyword decoration:rounding 0" >/dev/null
    notify-send -u low "Game Mode ON" "Blur, animations & gaps disabled for max FPS"
else
    hyprctl reload >/dev/null
    notify-send -u low "Game Mode OFF" "Crystal blur glass theme restored"
fi
