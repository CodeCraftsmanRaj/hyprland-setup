#!/usr/bin/env bash
#
# powermenu — Wofi power menu (Lock / Logout / Suspend / Reboot / Shutdown)
#
set -euo pipefail

choice="$(
    printf 'Lock\nLogout\nSuspend\nReboot\nShutdown\n' \
        | wofi --dmenu --prompt 'Power' --width 260 --height 250
)" || exit 0

case "$choice" in
    Lock)     hyprlock ;;
    Logout)   hyprctl dispatch exit ;;
    Suspend)  systemctl suspend ;;
    Reboot)   systemctl reboot ;;
    Shutdown) systemctl poweroff ;;
esac
