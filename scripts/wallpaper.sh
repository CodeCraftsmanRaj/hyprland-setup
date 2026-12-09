#!/usr/bin/env bash
#
# wallpaper — thumbnail picker + hyprpaper control
# Looks in ~/.config/hypr/wallpapers and ~/Pictures/Wallpapers
#   wallpaper            pick (Rofi grid)
#   wallpaper next       next wallpaper
#   wallpaper set FILE
#   wallpaper restore    re-apply the last one (used at login)
#
set -euo pipefail

DEFAULT_WALL="$HOME/.config/hypr/wallpaper.png"
STATE_FILE="$HOME/.config/hypr/current-wallpaper.local"

candidates() {
    [ -f "$DEFAULT_WALL" ] && echo "$DEFAULT_WALL"
    local dir
    for dir in "$HOME/.config/hypr/wallpapers" "$HOME/Pictures/Wallpapers"; do
        [ -d "$dir/" ] || continue
        find "$dir/" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort
    done
}

send() {
    hyprctl hyprpaper wallpaper ",$1,cover" >/dev/null 2>&1 ||
    hyprctl hyprpaper wallpaper ",$1"       >/dev/null 2>&1 ||
    hyprctl hyprpaper reload ",$1"          >/dev/null 2>&1
}

apply() {
    local file="$1"
    [ -f "$file" ] || { echo "no such file: $file" >&2; return 1; }
    printf '%s\n' "$file" > "$STATE_FILE"
    # keep the lock screen on the same picture
    local lock="$HOME/.config/hypr/colors.conf"
    [ -f "$lock" ] && sed -i "s|^\$wallpaper = .*|\$wallpaper = $file|" "$lock"
    if ! pgrep -x hyprpaper >/dev/null 2>&1; then
        nohup hyprpaper >/dev/null 2>&1 &
        sleep 0.5
    fi
    send "$file" || { notify-send -u critical "Wallpaper failed" "hyprpaper rejected $file"; return 1; }
}

case "${1:-pick}" in
    set) apply "${2:?usage: wallpaper set FILE}" ;;
    restore)
        file="$(cat "$STATE_FILE" 2>/dev/null || true)"
        [ -f "$file" ] || exit 0
        for _ in 1 2 3 4 5 6 7 8; do send "$file" && exit 0; sleep 0.4; done
        ;;
    next)
        mapfile -t walls < <(candidates)
        cur="$(cat "$STATE_FILE" 2>/dev/null || true)"
        n=0
        for i in "${!walls[@]}"; do [ "${walls[$i]}" = "$cur" ] && n=$(((i + 1) % ${#walls[@]})); done
        apply "${walls[$n]}"
        ;;
    pick)
        pkill -x rofi && exit 0
        mapfile -t walls < <(candidates)
        i="$(for w in "${walls[@]}"; do n="${w##*/}"; printf '%s\0icon\x1f%s\n' "${n%.*}" "$w"; done |
             rofi -dmenu -i -p 'Wallpaper' -format i -show-icons -theme grid)" || exit 0
        [ -n "$i" ] && apply "${walls[$i]}"
        ;;
    *) echo "usage: wallpaper [pick|next|set FILE|restore]" >&2; exit 1 ;;
esac
