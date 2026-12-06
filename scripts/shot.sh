#!/usr/bin/env bash
#
# shot — Wayland screenshot helper (grim + slurp)
#
#   shot area      select a region   (Print)
#   shot screen    full screen       (Shift+Print)
#   shot window    active window
#
# Every shot is saved to ~/Pictures/Screenshots/ AND copied to clipboard.
#
set -euo pipefail

DIR="$HOME/Pictures/Screenshots"
mkdir -p "$DIR"
FILE="$DIR/$(date +%Y%m%d-%H%M%S).png"

mode="${1:-area}"

case "$mode" in
    area)
        region="$(slurp 2>/dev/null)" || exit 0   # cancelled
        grim -g "$region" "$FILE"
        ;;
    screen)
        grim "$FILE"
        ;;
    window)
        geom="$(hyprctl activewindow -j | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')"
        grim -g "$geom" "$FILE"
        ;;
    *)
        echo "usage: shot area|screen|window" >&2
        exit 1
        ;;
esac

wl-copy < "$FILE"
notify-send -a "screenshot" -i "$FILE" "Screenshot" "$(basename "$FILE") → clipboard + $DIR"
echo "$FILE"
