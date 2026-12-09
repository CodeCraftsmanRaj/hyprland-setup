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

hide_active() {
    hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:magic", follow = false })' >/dev/null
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
        hide_active
        ;;
    toggle)
        n="$(minimized_count)"
        if [ "$n" -gt 0 ]; then
            hyprctl dispatch 'hl.dsp.workspace.toggle_special("magic")' >/dev/null
        else
            hide_active
        fi
        ;;
esac
