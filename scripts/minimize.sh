#!/usr/bin/env bash
#
# minimize — click-to-minimize / restore active window via special:magic
#   minimize status   JSON for Waybar pill
#   minimize toggle   if minimized windows exist, toggle special:magic; else minimize active
#   minimize hide     minimize active window to special:magic
#
set -euo pipefail

mode="${1:-toggle}"

minimized_count() {
    hyprctl clients -j | jq '[.[] | select(.workspace.name == "special:magic")] | length' 2>/dev/null || echo 0
}

case "$mode" in
    status)
        n="$(minimized_count)"
        if [ "$n" -gt 0 ]; then
            printf '{"text":"󰘔 %s","class":"has-minimized","tooltip":"%s minimized (Left: show/hide · Right: minimize active)"}\n' "$n" "$n"
        else
            printf '{"text":"󰖰","class":"empty","tooltip":"Left/Right click: minimize active window"}\n'
        fi
        ;;
    hide)
        hyprctl dispatch movetoworkspacesilent special:magic >/dev/null
        ;;
    toggle)
        n="$(minimized_count)"
        if [ "$n" -gt 0 ]; then
            hyprctl dispatch togglespecialworkspace magic >/dev/null
        else
            hyprctl dispatch movetoworkspacesilent special:magic >/dev/null
        fi
        ;;
esac
