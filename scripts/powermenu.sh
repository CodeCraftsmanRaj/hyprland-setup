#!/usr/bin/env bash
#
# powermenu — Rofi power menu (Lock / Suspend / Logout / Reboot / Shutdown)
#   powermenu          open the menu
#   powermenu logout   exit Hyprland and return to the login screen
#
# NOTE: with a Lua config, "hyprctl dispatch" takes Lua. The old
# "hyprctl dispatch exit" fails, which is what caused the dead-end logout.
#
set -uo pipefail

do_logout() {
    if [ "$(hyprctl dispatch 'hl.dsp.exit()' 2>&1)" = "ok" ]; then
        return 0
    fi
    # fallback: let logind end the session so SDDM comes back
    if [ -n "${XDG_SESSION_ID:-}" ]; then
        loginctl terminate-session "$XDG_SESSION_ID"
    else
        notify-send -u critical "Logout failed" "Switch to a TTY (Ctrl+Alt+F3) and run: loginctl terminate-user $USER"
        return 1
    fi
}

if [ "${1:-}" = "logout" ]; then
    do_logout
    exit
fi

pkill -x rofi && exit 0

choice="$(
    printf '%s\n' '󰌾' '󰒲' '󰍃' '󰜉' '󰐥' |
        rofi -dmenu -i -format i -theme powermenu \
             -mesg 'Lock · Suspend · Logout · Reboot · Shutdown'
)" || exit 0

case "$choice" in
    0) pidof hyprlock >/dev/null || hyprlock ;;
    1) systemctl suspend ;;
    2) do_logout ;;
    3) systemctl reboot ;;
    4) systemctl poweroff ;;
esac
