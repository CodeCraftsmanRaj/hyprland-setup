#!/usr/bin/env bash
#
# switch-session — flip between Hyprland and KDE Plasma (no dual boot!)
#
#   switch-session list          show current + available sessions
#   switch-session hyprland      default session → Hyprland (log out to use it)
#   switch-session plasma        default session → KDE Plasma
#   switch-session auto          restore "remember last used" behaviour
#
# From a TTY (Ctrl+Alt+F3) this launches the session directly instead.
#
set -euo pipefail

c_ok()   { printf '\033[1;32m%s\033[0m\n' "$*"; }
c_info() { printf '\033[1;36m%s\033[0m\n' "$*"; }
c_warn() { printf '\033[1;33m%s\033[0m\n' "$*"; }
c_err()  { printf '\033[1;31m%s\033[0m\n' "$*" >&2; }

SESSIONS_DIR=/usr/share/wayland-sessions
XSESSIONS_DIR=/usr/share/xsessions
ASS_FILE="/var/lib/AccountsService/users/$USER"

session_desktop() {   # hyprland|plasma → desktop-file name
    case "$1" in
        hyprland) echo "hyprland.desktop" ;;
        plasma)   echo "plasma.desktop" ;;
        *) return 1 ;;
    esac
}

list_sessions() {
    c_info "Current session: ${XDG_CURRENT_DESKTOP:-unknown} (${XDG_SESSION_TYPE:-unknown})"
    echo
    echo "Available Wayland sessions:"
    for f in "$SESSIONS_DIR"/*.desktop; do
        [ -e "$f" ] || continue
        name="$(basename "$f")"
        mark=" "
        [ -f "$ASS_FILE" ] && grep -q "^Session=${name%.desktop}$\|^Session=$name$" "$ASS_FILE" 2>/dev/null && mark="→"
        printf '  %s %s\n' "$mark" "$name"
    done
    echo
    echo "Available X11 sessions:"
    for f in "$XSESSIONS_DIR"/*.desktop; do
        [ -e "$f" ] || continue
        printf '    %s\n' "$(basename "$f")"
    done
}

set_default() {   # $1 = desktop file name (e.g. hyprland.desktop), or empty for auto
    local sess="$1"
    if [ ! -f "$ASS_FILE" ]; then
        sudo tee "$ASS_FILE" >/dev/null <<EOF
[User]
Language=
Session=$sess
EOF
    else
        if [ -n "$sess" ]; then
            if grep -q '^Session=' "$ASS_FILE"; then
                sudo sed -i "s|^Session=.*|Session=$sess|" "$ASS_FILE"
            else
                echo "Session=$sess" | sudo tee -a "$ASS_FILE" >/dev/null
            fi
        else
            sudo sed -i '/^Session=/d' "$ASS_FILE"
        fi
    fi
    sudo chown root:root "$ASS_FILE"
    chmod 644 "$ASS_FILE" 2>/dev/null || true
}

on_tty_launch() {   # $1 = desktop file
    local file="$1" exec_line
    exec_line="$(grep -m1 '^Exec=' "/usr/share/wayland-sessions/$file" | cut -d= -f2- | cut -f1 -d' ')"
    [ -n "$exec_line" ] || { c_warn "no Exec found in $file"; exit 1; }
    c_info "Launching $exec_line on this TTY…"
    exec "$exec_line"
}

target="${1:-list}"

case "$target" in
    list|-l|--list)
        list_sessions
        ;;
    hyprland|plasma)
        desk="$(session_desktop "$target")"
        [ -f "$SESSIONS_DIR/$desk" ] || { c_err "$desk not installed"; exit 1; }
        if [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
            # inside a graphical session → just set the default, don't kill anything
            set_default "$desk"
            c_ok "Default session set to: $target"
            c_info "Log out of your current session — SDDM will start $target next."
            c_info "(or pick it manually with the gear icon on the login screen)"
        else
            on_tty_launch "$desk"
        fi
        ;;
    auto)
        set_default ""
        c_ok "Default session restored to: last session used"
        ;;
    *)
        echo "usage: switch-session list|hyprland|plasma|auto" >&2
        exit 1
        ;;
esac
