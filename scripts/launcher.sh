#!/usr/bin/env bash
#
# launcher — SUPER+R: app grid with profile panel, plus run / files / windows tabs
#
set -euo pipefail

pkill -x rofi && exit 0 || true

STATE="$HOME/.local/state/hyprsetup"
avatar="$STATE/avatar.png"
[ -f "$avatar" ] || avatar="$HOME/.config/hypr/avatar-default.png"
wall="$(cat "$HOME/.config/hypr/current-wallpaper.local" 2>/dev/null || true)"
[ -f "$wall" ] || wall="$HOME/.config/hypr/wallpaper.png"

hour=$((10#$(date +%H)))
if   [ "$hour" -lt 12 ]; then greet="Good morning"
elif [ "$hour" -lt 17 ]; then greet="Good afternoon"
else greet="Good evening"
fi

exec rofi -show drun -theme launcher -theme-str "
    sidebar        { background-image: url(\"$wall\", height); }
    avatar         { background-image: url(\"$avatar\", width); }
    textbox-greet  { content: \"$greet,\"; }
    textbox-user   { content: \"${USER}\"; }
"
