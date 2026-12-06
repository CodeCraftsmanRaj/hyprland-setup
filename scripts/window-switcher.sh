#!/usr/bin/env bash
#
# window-switcher — fuzzy-search and focus any open window via Wofi
#
set -euo pipefail

pkill -x wofi && exit 0 || true

choice="$(
    hyprctl clients -j | jq -r '
        .[] | select(.mapped == true) |
        "\(.address)\t[\(.workspace.name)] \(.class): \(.title)"
    ' | wofi --dmenu --prompt 'Windows' --width 640 --height 380
)" || exit 0

addr="${choice%%$'\t'*}"
[ -n "$addr" ] && hyprctl dispatch focuswindow "address:$addr" >/dev/null
