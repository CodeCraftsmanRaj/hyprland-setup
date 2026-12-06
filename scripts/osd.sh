#!/usr/bin/env bash
#
# osd — volume & brightness control with sleek Mako progress-bar OSD
#
#   osd vol up|down|mute|mic
#   osd bright up|down
#
set -euo pipefail

kind="${1:-}"
action="${2:-}"

case "$kind" in
    vol)
        case "$action" in
            up)   wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+ ;;
            down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
            mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
            mic)
                wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
                state="$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@)"
                if echo "$state" | grep -q "MUTED"; then
                    notify-send -u low -h string:x-canonical-private-synchronous:osd-mic "Microphone" "Muted" -t 1400
                else
                    notify-send -u low -h string:x-canonical-private-synchronous:osd-mic "Microphone" "Active" -t 1400
                fi
                exit 0
                ;;
        esac
        info="$(wpctl get-volume @DEFAULT_AUDIO_SINK@)"
        pct="$(echo "$info" | awk '{printf "%d", $2 * 100}')"
        [ "$pct" -gt 100 ] && bar=100 || bar="$pct"
        if echo "$info" | grep -q "MUTED"; then
            notify-send -u low -h string:x-canonical-private-synchronous:osd -h int:value:0 "Volume" "Muted" -t 1400
        else
            notify-send -u low -h string:x-canonical-private-synchronous:osd -h "int:value:$bar" "Volume" "${pct}%" -t 1400
        fi
        ;;
    bright)
        case "$action" in
            up)   brightnessctl -q set +5% ;;
            down) brightnessctl -q set 5%- ;;
        esac
        pct="$(brightnessctl -m | awk -F, '{gsub(/%/,"",$4); print $4}')"
        notify-send -u low -h string:x-canonical-private-synchronous:osd -h "int:value:$pct" "Brightness" "${pct}%" -t 1400
        ;;
esac
