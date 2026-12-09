#!/usr/bin/env bash
#
# web — open your browser: Zen if installed, otherwise Chrome / Firefox
#   web [URL…]      open
#   web default     make Zen the default browser (also affects KDE)
#
set -euo pipefail

zen_bin() { command -v zen-browser || command -v zen || true; }
zen_flatpak() { command -v flatpak >/dev/null 2>&1 && flatpak info app.zen_browser.zen >/dev/null 2>&1; }

if [ "${1:-}" = "default" ]; then
    for d in zen.desktop zen-browser.desktop app.zen_browser.zen.desktop; do
        for dir in "$HOME/.local/share" /usr/share /var/lib/flatpak/exports/share; do
            if [ -f "$dir/applications/$d" ]; then
                xdg-settings set default-web-browser "$d"
                echo "default browser: $d"
                exit 0
            fi
        done
    done
    echo "Zen is not installed" >&2
    exit 1
fi

bin="$(zen_bin)"
if [ -n "$bin" ]; then exec "$bin" "$@"; fi
if zen_flatpak; then exec flatpak run app.zen_browser.zen "$@"; fi
if command -v google-chrome-stable >/dev/null 2>&1; then
    exec google-chrome-stable --ozone-platform-hint=auto --enable-features=WaylandLinuxDrmSyncobj "$@"
fi
if command -v firefox >/dev/null 2>&1; then exec firefox "$@"; fi
notify-send "Browser" "No browser found"
