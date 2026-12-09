#!/usr/bin/env bash
#
# powermode — Power Saver / Balanced / Performance (power-profiles-daemon)
#   powermode           pick from a menu
#   powermode cycle     next mode
#   powermode set power-saver|balanced|performance
#   powermode status    JSON for Waybar
#
set -euo pipefail

have() { command -v powerprofilesctl >/dev/null 2>&1; }

available() {   # only the modes this laptop actually offers, saver first
    local list m
    list="$(powerprofilesctl list)"
    for m in power-saver balanced performance; do
        grep -qE "^[* ] *$m:" <<<"$list" && echo "$m"
    done
}

label() {
    case "$1" in
        power-saver) echo '󰌪  Power Saver' ;;
        balanced)    echo '󰾅  Balanced' ;;
        performance) echo '󰓅  Performance' ;;
    esac
}

set_mode() {
    if powerprofilesctl set "$1"; then
        notify-send -u low -h string:x-canonical-private-synchronous:power "Power mode" "$(label "$1")" -t 1600
    else
        notify-send -u critical "Power mode" "Could not switch to $1"
    fi
    pkill -RTMIN+8 -x waybar 2>/dev/null || true
}

if [ "${1:-}" = "status" ]; then
    if have && cur="$(powerprofilesctl get 2>/dev/null)"; then
        icon="$(label "$cur")"; icon="${icon%% *}"
        printf '{"text":"%s","class":"%s","tooltip":"Power mode: %s (click: choose · right: next)"}\n' "$icon" "$cur" "$cur"
    else
        printf '{"text":"󰾅","class":"missing","tooltip":"power-profiles-daemon is not running"}\n'
    fi
    exit 0
fi

have || { notify-send -u critical "Power mode" "Install and enable power-profiles-daemon"; exit 1; }
mapfile -t modes < <(available)
cur="$(powerprofilesctl get)"

case "${1:-menu}" in
    set) set_mode "${2:?usage: powermode set MODE}" ;;
    cycle)
        for i in "${!modes[@]}"; do
            [ "${modes[$i]}" = "$cur" ] && { set_mode "${modes[$(((i + 1) % ${#modes[@]}))]}"; exit; }
        done
        ;;
    menu)
        pkill -x rofi && exit 0
        active=0
        for i in "${!modes[@]}"; do [ "${modes[$i]}" = "$cur" ] && active=$i; done
        i="$(for m in "${modes[@]}"; do label "$m"; done |
             rofi -dmenu -i -p 'Power mode' -format i -a "$active" -selected-row "$active" -theme list)" || exit 0
        [ -n "$i" ] && set_mode "${modes[$i]}"
        ;;
    *) echo "usage: powermode [menu|cycle|set MODE|status]" >&2; exit 1 ;;
esac
