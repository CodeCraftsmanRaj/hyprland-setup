#!/usr/bin/env bash
#
# powermenu — Wofi power menu (Lock / Logout / Suspend / Reboot / Shutdown)
#   powermenu          open Wofi menu
#   powermenu logout   cleanly exit Hyprland + terminate user session (NVIDIA/SDDM safe)
#
set -euo pipefail

do_logout() {
    if command -v hyprshutdown >/dev/null 2>&1; then
        hyprshutdown --post-cmd "bash -c 'sleep 0.3; loginctl terminate-user \"\$USER\" 2>/dev/null || true; pkill -KILL -u \"\$USER\" 2>/dev/null || true'"
    else
        nohup bash -c "hyprctl dispatch exit || true; sleep 0.6; loginctl terminate-user \"$USER\" 2>/dev/null || true; pkill -KILL -u \"$USER\" 2>/dev/null || true" >/dev/null 2>&1 &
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
