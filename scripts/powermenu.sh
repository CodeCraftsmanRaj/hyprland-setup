#!/usr/bin/env bash
#
# powermenu — Wofi power menu (Lock / Logout / Suspend / Reboot / Shutdown)
#   powermenu          open Wofi menu
#   powermenu logout   gracefully close apps & daemons, then exit Hyprland cleanly
#
set -euo pipefail

do_logout() {
    if command -v hyprshutdown >/dev/null 2>&1; then
        hyprshutdown
        return 0
    fi

    # Close client windows gracefully first so start-hyprland exits with 0 (no SDDM crash)
    local cmds
    cmds="$(hyprctl -j clients 2>/dev/null | jq -r '.[] | "dispatch closewindow address:\(.address);"' || true)"
    if [ -n "$cmds" ]; then
        hyprctl --batch "$cmds" >/dev/null 2>&1 || true
        sleep 0.4
    fi

    for p in waybar hyprpaper mako hypridle nm-applet; do
        pkill -TERM -x "$p" 2>/dev/null || true
    done
    sleep 0.2
    hyprctl dispatch exit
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
