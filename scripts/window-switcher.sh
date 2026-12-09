#!/usr/bin/env bash
#
# window-switcher — fuzzy-search and focus any open window via Rofi
#
set -euo pipefail

pkill -x rofi && exit 0 || true

clients="$(hyprctl clients -j | jq '[.[] | select(.mapped == true)]')"

index="$(
    jq -r '.[] | "[\(.workspace.name)]  \(.class): \(.title)\u0000icon\u001f\(.class)"' <<<"$clients" |
        rofi -dmenu -i -p 'Windows' -format i -show-icons -theme list
)" || exit 0
[ -n "$index" ] || exit 0

addr="$(jq -r --argjson i "$index" '.[$i].address' <<<"$clients")"
hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null
