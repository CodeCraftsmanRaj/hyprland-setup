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
    waybar rofi mako cliphist
    # terminal
    kitty
    # screenshots + clipboard
    grim slurp wl-clipboard libnotify jq
    # desktop glue
    network-manager-applet playerctl brightnessctl pavucontrol
    # fonts + icons
    ttf-jetbrains-mono-nerd papirus-icon-theme
    # profile picture resizing
    imagemagick
)

CONFIG_DIRS=(hypr waybar rofi mako kitty)
SCRIPTS=(memory-cleanup vm-teardown switch-session shot keybinds gamemode window-switcher powermenu wallpaper calc osd clipboard emoji minimize theme glass powermode launcher profile-card web)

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

    # power modes (skipped if TLP already manages power; the two conflict)
    if pacman -Qq tlp >/dev/null 2>&1; then
        c_warn "    TLP is installed — skipping power-profiles-daemon (power mode button stays inactive)"
    else
        command -v powerprofilesctl >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm power-profiles-daemon
        sudo pacman -S --needed --noconfirm python-gobject
        sudo systemctl enable --now power-profiles-daemon.service ||
            c_warn "    could not enable power-profiles-daemon"
    fi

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

    # remove the old wofi link left by earlier versions
    if [ -L "$HOME/.config/wofi" ] && [[ "$(readlink "$HOME/.config/wofi")" == "$CONFIG_SRC/"* ]]; then
        rm "$HOME/.config/wofi"
    fi

    # colour files for the current theme
    "$REPO_DIR/scripts/theme.sh" init
    c_ok "    theme files generated"

    # ── Zen browser (AUR or Flatpak) ────────────────────────────────────────
    if command -v zen-browser >/dev/null 2>&1 || command -v zen >/dev/null 2>&1 ||
       { command -v flatpak >/dev/null 2>&1 && flatpak info app.zen_browser.zen >/dev/null 2>&1; }; then
        c_ok "==> Zen browser already installed"
    elif command -v paru >/dev/null 2>&1; then
        c_info "==> Installing Zen browser (AUR, via paru)…"
        paru -S --needed zen-browser-bin || c_warn "    Zen not installed; SUPER+B falls back to Chrome/Firefox"
    elif command -v yay >/dev/null 2>&1; then
        c_info "==> Installing Zen browser (AUR, via yay)…"
        yay -S --needed zen-browser-bin || c_warn "    Zen not installed; SUPER+B falls back to Chrome/Firefox"
    else
        c_warn "==> For Zen: install yay/paru then 'yay -S zen-browser-bin', or 'flatpak install flathub app.zen_browser.zen'"
    fi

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

    # inside a running Hyprland session: restart the bar etc. so changes show now
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        hyprctl reload >/dev/null || true
        pkill -x wofi 2>/dev/null || true
        for p in waybar mako hypridle; do pkill -x "$p" 2>/dev/null || true; done
        sleep 0.5
        for p in waybar mako hypridle; do
            hyprctl dispatch "hl.dsp.exec_cmd(\"$p\")" >/dev/null || true
        done
        pgrep -x wl-paste >/dev/null || {
            hyprctl dispatch 'hl.dsp.exec_cmd("wl-paste --type text --watch cliphist store")' >/dev/null || true
            hyprctl dispatch 'hl.dsp.exec_cmd("wl-paste --type image --watch cliphist store")' >/dev/null || true
        }
        c_ok "==> Reloaded the running session (restart open terminals once)"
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
  SUPER+Return      terminal (kitty)      SUPER+R        app launcher (rofi)
  SUPER+Q           close window          SUPER+SHIFT+Q  exit Hyprland
  SUPER+1..9        switch workspace      SUPER+SHIFT+1..9 move window to ws
  SUPER+F           fullscreen             SUPER+V        floating toggle
  SUPER+SHIFT+V     clipboard history      SUPER+L        lock screen
  SUPER+E           file manager (Dolphin) SUPER+B       browser (Zen)
  SUPER+O           glass toggle          SUPER+SHIFT+T  themes
  SUPER+C           clipboard             SUPER+SHIFT+P  power mode
  SUPER+I           profile
  Print             screenshot (area)      Shift+Print   screenshot (screen)
  SUPER+SHIFT+M     memory-cleanup         SUPER+SHIFT+X vm-teardown

Troubleshooting:  hypr-doctor   (checks packages, links, config validity)
EOF
}

main "$@"
