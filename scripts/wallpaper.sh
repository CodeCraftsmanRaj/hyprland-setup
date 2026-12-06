#!/usr/bin/env bash
#
# wallpaper — pick and apply a wallpaper live via Wofi + hyprpaper
# Looks in ~/.config/hypr/wallpapers, ~/.config/hypr/wallpaper.png, and ~/Pictures/Wallpapers
#
set -euo pipefail

pkill -x wofi && exit 0 || true

REPO_WALLS="$HOME/.config/hypr/wallpapers"
WALL_DIR="$HOME/Pictures/Wallpapers"
DEFAULT_WALL="$HOME/.config/hypr/wallpaper.png"
STATE_FILE="$HOME/.config/hypr/current-wallpaper.local"

candidates() {
    [ -f "$DEFAULT_WALL" ] && echo "$DEFAULT_WALL"
    for dir in "$REPO_WALLS" "$WALL_DIR"; do
        if [ -d "$dir" ]; then
            find "$dir" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort
        fi
    done
}

choice="$(candidates | wofi --dmenu --prompt 'Wallpaper' --width 600 --height 360)" || exit 0
[ -n "$choice" ] || exit 0

printf '%s\n' "$choice" > "$STATE_FILE"
hyprctl hyprpaper reload ",$choice" >/dev/null
notify-send -u low "Wallpaper updated" "$(basename "$choice")"
