#!/usr/bin/env bash
#
# wallpaper — pick and apply a wallpaper live via Wofi + hyprpaper
# Looks in ~/Pictures/Wallpapers and ~/.config/hypr/wallpaper.png
#
set -euo pipefail

pkill -x wofi && exit 0 || true

WALL_DIR="$HOME/Pictures/Wallpapers"
DEFAULT_WALL="$HOME/.config/hypr/wallpaper.png"

candidates() {
    [ -f "$DEFAULT_WALL" ] && echo "$DEFAULT_WALL"
    if [ -d "$WALL_DIR" ]; then
        find "$WALL_DIR" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort
    fi
}

choice="$(candidates | wofi --dmenu --prompt 'Wallpaper' --width 600 --height 360)" || exit 0
[ -n "$choice" ] || exit 0

hyprctl hyprpaper reload ",$choice" >/dev/null
notify-send -u low "Wallpaper updated" "$(basename "$choice")"
