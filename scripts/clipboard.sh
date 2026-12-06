#!/usr/bin/env bash
#
# clipboard — Wofi clipboard history picker (properly decodes cliphist entries)
#
set -euo pipefail

pkill -x wofi && exit 0 || true

choice="$(
    {
        printf '🗑️  Clear clipboard history\n'
        cliphist list
    } | wofi --dmenu --prompt 'Clipboard' --width 580 --height 400
)" || exit 0

[ -n "$choice" ] || exit 0

if [ "$choice" = "🗑️  Clear clipboard history" ]; then
    cliphist wipe
    notify-send -u low "Clipboard" "History cleared"
else
    printf '%s\n' "$choice" | cliphist decode | wl-copy
fi
