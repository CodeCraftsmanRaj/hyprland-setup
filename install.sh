#!/usr/bin/env bash
#
# hyprland-setup — installer for Arch / EndeavourOS (Wayland)
#
# What it does:
#   1. Installs Hyprland + companion packages from the official repos
#   2. Backs up any existing ~/.config/{hypr,waybar,wofi,mako,kitty}
#   3. Symlinks this repo's configs into ~/.config (KDE Plasma untouched)
#   4. Symlinks helper scripts into ~/.local/bin
#
# Safe to run alongside KDE Plasma — nothing of your current DE is removed.
# Run it with:  ./install.sh
#
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="$REPO_DIR/config"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$HOME/.config/backups/hyprland-setup-$STAMP"

PACKAGES=(
    # compositor + session
    hyprland xdg-desktop-portal-hyprland
    # hypr ecosystem
    hyprpaper hyprlock hypridle
    # bar / launcher / notifications
    waybar wofi mako cliphist
    # terminal
    kitty
    # screenshots + clipboard
    grim slurp wl-clipboard libnotify jq
    # desktop glue
    network-manager-applet playerctl brightnessctl pavucontrol
    # fonts
    ttf-jetbrains-mono-nerd
)

CONFIG_DIRS=(hypr waybar wofi mako kitty)
SCRIPTS=(memory-cleanup vm-teardown switch-session shot keybinds gamemode window-switcher powermenu wallpaper calc osd clipboard emoji minimize)

c_ok()   { printf '\033[1;32m%s\033[0m\n' "$*"; }
c_info() { printf '\033[1;36m%s\033[0m\n' "$*"; }
c_warn() { printf '\033[1;33m%s\033[0m\n' "$*"; }
c_err()  { printf '\033[1;31m%s\033[0m\n' "$*" >&2; }

main() {
    # ── sanity checks ────────────────────────────────────────────────────────
    command -v pacman >/dev/null 2>&1 || { c_err "pacman not found — this installer targets Arch-based distros."; exit 1; }
    [ -d "$CONFIG_SRC" ] || { c_err "config/ directory missing next to install.sh"; exit 1; }

    c_info "==> hyprland-setup installer"
    echo     "    repo:   $REPO_DIR"
    echo     "    configs:$CONFIG_SRC"
    echo

    # ── 1. packages ──────────────────────────────────────────────────────────
    c_info "==> Installing packages (sudo required)…"
    sudo -v || { c_err "sudo authentication failed"; exit 1; }
    sudo pacman -S --needed --noconfirm "${PACKAGES[@]}"
    c_ok    "    packages up to date"

    # keep sudo alive for the rest of the run
    ( while true; do sudo -n true; sleep 50; done ) 2>/dev/null &
    SUDO_KEEPALIVE_PID=$!
    trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

    # ── 2. back up existing configs (never overwrite blindly) ───────────────
    local need_backup=0
    for d in "${CONFIG_DIRS[@]}"; do
        [ -e "$HOME/.config/$d" ] && [ ! -L "$HOME/.config/$d" ] && need_backup=1
    done
    if [ "$need_backup" -eq 1 ]; then
        mkdir -p "$BACKUP_DIR"
        for d in "${CONFIG_DIRS[@]}"; do
            if [ -e "$HOME/.config/$d" ] && [ ! -L "$HOME/.config/$d" ]; then
                mv "$HOME/.config/$d" "$BACKUP_DIR/$d"
                c_ok "    backed up ~/.config/$d -> $BACKUP_DIR/$d"
            fi
        done
    fi

    # ── 3. link configs ──────────────────────────────────────────────────────
    mkdir -p "$HOME/.config" "$HOME/.local/bin"
    for d in "${CONFIG_DIRS[@]}"; do
        ln -sfn "$CONFIG_SRC/$d" "$HOME/.config/$d"
        c_ok "    linked ~/.config/$d -> $CONFIG_SRC/$d"
    done

    # ── 4. link helper scripts ──────────────────────────────────────────────
    for s in "${SCRIPTS[@]}"; do
        chmod +x "$REPO_DIR/scripts/$s.sh"
        ln -sfn "$REPO_DIR/scripts/$s.sh" "$HOME/.local/bin/$s"
        c_ok "    linked ~/.local/bin/$s"
    done
    chmod +x "$REPO_DIR/scripts/doctor.sh"
    ln -sfn "$REPO_DIR/scripts/doctor.sh" "$HOME/.local/bin/hypr-doctor"
    c_ok "    linked ~/.local/bin/hypr-doctor"

    # ── 5. validate the compositor config (Hyprland 0.57+ = Lua) ────────────
    c_info "==> Validating config…"
    if command -v Hyprland >/dev/null 2>&1; then
        result="$(Hyprland --verify-config 2>&1 | tail -1)"
        if [ "$result" = "config ok" ]; then
            c_ok "    Hyprland --verify-config: config ok"
        else
            c_err "    Config error: $result"
            c_err "    Fix config/hypr/hyprland.lua before booting (or run: hypr-doctor)"
            exit 1
        fi
    fi

    # ── 6. verify session registration ──────────────────────────────────────
    if [ -f /usr/share/wayland-sessions/hyprland.desktop ]; then
        c_ok "==> Hyprland session registered (SDDM will list it)"
    else
        c_warn "==> /usr/share/wayland-sessions/hyprland.desktop not found."
        c_warn "    Creating it manually…"
        printf '[Desktop Entry]\nName=Hyprland\nComment=An intelligent Wayland compositor\nExec=Hyprland\nType=Application\nDesktopNames=Hyprland\n' \
            | sudo tee /usr/share/wayland-sessions/hyprland.desktop >/dev/null
    fi

    echo
    c_ok "==> DONE. KDE Plasma was not touched."
    echo
    cat <<'EOF'
Next steps:
  1. Log out of Plasma (or reboot).
  2. On the SDDM login screen, click the gear/session icon (bottom-right)
     and pick "Hyprland", then log in.
  3. SDDM remembers your last choice — switching back to Plasma later is
     the same gear icon. Or run:  switch-session list

Keybinds (SUPER = Win key):
  SUPER+Return      terminal (kitty)      SUPER+R        app launcher (wofi)
  SUPER+Q           close window          SUPER+SHIFT+Q  exit Hyprland
  SUPER+1..9        switch workspace      SUPER+SHIFT+1..9 move window to ws
  SUPER+F           fullscreen             SUPER+V        floating toggle
  SUPER+SHIFT+V     clipboard history      SUPER+L        lock screen
  SUPER+E           file manager (Dolphin) SUPER+B       browser (Chrome)
  Print             screenshot (area)      Shift+Print   screenshot (screen)
  SUPER+SHIFT+M     memory-cleanup         SUPER+SHIFT+X vm-teardown

Troubleshooting:  hypr-doctor   (checks packages, links, config validity)
EOF
}

main "$@"
