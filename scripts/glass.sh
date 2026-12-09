#!/usr/bin/env bash
#
# glass — switch how see-through the desktop is
#   glass toggle    frosted (blurred, translucent) ⇄ clear (see-through)
#   glass solid     opaque, for reading or screen sharing
#   glass frosted | clear
#   glass status    JSON for Waybar
#
set -euo pipefail

SELF_DIR="$(dirname -- "$(readlink -f -- "$0")")"
STATE="$HOME/.local/state/hyprsetup"
mkdir -p "$STATE"
now="$(cat "$STATE/glass" 2>/dev/null || echo frosted)"

apply() {
    echo "$1" > "$STATE/glass"
    "$SELF_DIR/theme.sh" apply
    pkill -RTMIN+9 -x waybar 2>/dev/null || true
    notify-send -u low -h string:x-canonical-private-synchronous:glass "Glass" "$1" -t 1400
}

case "${1:-toggle}" in
    toggle) if [ "$now" = "clear" ]; then apply frosted; else apply clear; fi ;;
    frosted|clear|solid) apply "$1" ;;
    status)
        case "$now" in
            clear) icon='󰂵' ;;
            solid) icon='󰝤' ;;
            *)     icon='󰂷' ;;
        esac
        printf '{"text":"%s","class":"%s","tooltip":"Glass: %s (click: frosted/clear · right: solid)"}\n' "$icon" "$now" "$now"
        ;;
    *) echo "usage: glass toggle|frosted|clear|solid|status" >&2; exit 1 ;;
esac
