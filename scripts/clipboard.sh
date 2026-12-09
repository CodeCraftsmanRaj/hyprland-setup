#!/usr/bin/env bash
#
# clipboard — searchable clipboard history with image previews (cliphist + Rofi)
#   Enter        copy the entry
#   Alt+Delete   remove the entry
#   Alt+C        clear all history
#
set -euo pipefail

pkill -x rofi && exit 0 || true

thumbs="${XDG_RUNTIME_DIR:-/tmp}/cliphist-thumbs"
mkdir -p "$thumbs"
trap 'rm -rf "$thumbs"' EXIT

while true; do
    entries=()
    mapfile -t entries < <(cliphist list)

    rows() {
        local line id text
        for line in "${entries[@]}"; do
            id="${line%%$'\t'*}"
            text="${line#*$'\t'}"
            if [[ "$text" =~ ^\[\[\ binary\ data.*(png|jpg|jpeg|bmp|webp) ]]; then
                [ -f "$thumbs/$id" ] || printf '%s' "$line" | cliphist decode > "$thumbs/$id"
                printf '%s\0icon\x1f%s\n' "$text" "$thumbs/$id"
            else
                printf '%s\n' "$text"
            fi
        done
    }

    rc=0
    i="$(rows | rofi -dmenu -i -p 'Clipboard' -format i -show-icons -theme list \
            -mesg 'Enter: copy · Alt+Delete: remove · Alt+C: clear all' \
            -kb-custom-1 'Alt+Delete' -kb-custom-2 'Alt+c')" || rc=$?

    case "$rc" in
        0)  [ -n "$i" ] && printf '%s' "${entries[$i]}" | cliphist decode | wl-copy
            exit 0 ;;
        10) [ -n "$i" ] && printf '%s' "${entries[$i]}" | cliphist delete ;;
        11) cliphist wipe
            notify-send -u low "Clipboard" "History cleared"
            exit 0 ;;
        *)  exit 0 ;;
    esac
done
