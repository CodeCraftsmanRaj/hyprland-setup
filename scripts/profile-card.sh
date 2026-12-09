#!/usr/bin/env bash
#
# profile-card — your profile: system summary and quick settings
#   profile-card                  open
#   profile-card avatar [FILE]    set your picture (launcher + lock screen)
#
set -euo pipefail

SELF_DIR="$(dirname -- "$(readlink -f -- "$0")")"
STATE="$HOME/.local/state/hyprsetup"
mkdir -p "$STATE"

set_avatar() {
    local file="${1:-}"
    if [ -z "$file" ]; then
        local pics=() i
        mapfile -t pics < <(find "$HOME/Pictures" "$HOME/Downloads" -maxdepth 2 -type f \
            \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) 2>/dev/null | sort)
        [ "${#pics[@]}" -gt 0 ] || { notify-send "Profile" "Put an image in ~/Pictures first"; return; }
        i="$(for p in "${pics[@]}"; do printf '%s\0icon\x1f%s\n' "${p##*/}" "$p"; done |
             rofi -dmenu -i -p 'Picture' -format i -show-icons -theme grid)" || return 0
        [ -n "$i" ] || return 0
        file="${pics[$i]}"
    fi
    magick "$file" -auto-orient -resize 400x400^ -gravity center -extent 400x400 "PNG32:$STATE/avatar.png"
    "$SELF_DIR/theme.sh" init
    notify-send -u low -i "$STATE/avatar.png" "Profile" "Picture updated"
}

if [ "${1:-}" = "avatar" ]; then
    set_avatar "${2:-}"
    exit
fi

pkill -x rofi && exit 0 || true

avatar="$STATE/avatar.png"
[ -f "$avatar" ] || avatar="$HOME/.config/hypr/avatar-default.png"
battery="$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1 || true)"
mode="$(powerprofilesctl get 2>/dev/null || echo n/a)"
theme="$(cat "$STATE/theme" 2>/dev/null || echo neon)"
glass="$(cat "$STATE/glass" 2>/dev/null || echo frosted)"
info="$USER@$(uname -n)
$(uptime -p)
Battery ${battery:-n/a}% · $mode
Theme $theme · $glass"

choice="$(printf '%s\n' \
    '󰄄  Change picture' '󰏘  Themes' '󰸉  Wallpapers' '󰂷  Toggle glass' \
    '󰾅  Power mode' '󰅍  Clipboard' '󰐥  Power menu' |
    rofi -dmenu -i -format i -mesg "$info" -theme profile \
         -theme-str "avatar { background-image: url(\"$avatar\", width); }")" || exit 0

case "$choice" in
    0) set_avatar ;;
    1) exec "$SELF_DIR/theme.sh" ;;
    2) exec "$SELF_DIR/wallpaper.sh" ;;
    3) exec "$SELF_DIR/glass.sh" toggle ;;
    4) exec "$SELF_DIR/powermode.sh" ;;
    5) exec "$SELF_DIR/clipboard.sh" ;;
    6) exec "$SELF_DIR/powermenu.sh" ;;
esac
