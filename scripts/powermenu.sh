#!/usr/bin/env bash
#
# powermenu — Wofi power menu (Lock / Logout / Suspend / Reboot / Shutdown)
#   powermenu          open Wofi menu
#   powermenu logout   cleanly exit Hyprland + terminate user session (NVIDIA/SDDM safe)
#
set -euo pipefail

do_logout() {
    local sid="${XDG_SESSION_ID:-}"
    if command -v hyprshutdown >/dev/null 2>&1; then
        hyprshutdown --post-cmd "sh -c 'loginctl terminate-session \"$sid\" 2>/dev/null || pkill -KILL -u \"\$USER\"'"
    else
        hyprctl dispatch exit || true
        sleep 0.5
        [ -n "$sid" ] && loginctl terminate-session "$sid" 2>/dev/null || true
    fi
}

if [ "${1:-}" = "logout" ]; then
    do_logout
    exit 0
fi

choice="$(
    printf 'Lock\nLogout\nSuspend\nReboot\nShutdown\n' \
        | wofi --dmenu --prompt 'Power' --width 260 --height 250
)" || exit 0

sleep 0.1

case "${choice,,}" in
    *lock*)     hyprlock ;;
    *logout*)   do_logout ;;
    *suspend*)  systemctl suspend ;;
    *reboot*)   systemctl reboot ;;
    *shutdown*) systemctl poweroff ;;
esac
