#!/usr/bin/env bash
#
# powermenu — Wofi power menu (Lock / Logout / Suspend / Reboot / Shutdown)
#
set -euo pipefail

choice="$(
    printf 'Lock\nLogout\nSuspend\nReboot\nShutdown\n' \
        | wofi --dmenu --prompt 'Power' --width 260 --height 250
)" || exit 0

sleep 0.1

case "${choice,,}" in
    *lock*)     hyprlock ;;
    *logout*)   hyprshutdown 2>/dev/null || hyprctl dispatch exit || loginctl terminate-session "${XDG_SESSION_ID:-}" ;;
    *suspend*)  systemctl suspend ;;
    *reboot*)   systemctl reboot ;;
    *shutdown*) systemctl poweroff ;;
esac
