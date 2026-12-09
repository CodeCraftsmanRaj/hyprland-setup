#!/usr/bin/env bash
#
# hyprland-setup — uninstaller
#
#   ./uninstall.sh           remove symlinks + restore your backed-up configs
#   ./uninstall.sh --purge   also remove the installed packages
#
# Never deletes data: configs it removes are restored from the backup created
# by install.sh (or left untouched if you keep the symlinks).
#
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="$REPO_DIR/config"
CONFIG_DIRS=(hypr waybar rofi mako kitty)
SCRIPTS=(memory-cleanup vm-teardown switch-session shot hypr-doctor keybinds gamemode window-switcher powermenu wallpaper calc osd clipboard emoji minimize theme glass powermode launcher profile-card web)

PACKAGES=(
    hyprland xdg-desktop-portal-hyprland hyprpaper hyprlock hypridle
    waybar rofi mako cliphist kitty grim slurp wl-clipboard
    network-manager-applet playerctl brightnessctl ttf-jetbrains-mono-nerd
)

PURGE=0
[ "${1:-}" = "--purge" ] && PURGE=1

c_ok()   { printf '\033[1;32m%s\033[0m\n' "$*"; }
c_info() { printf '\033[1;36m%s\033[0m\n' "$*"; }

# newest backup dir made by install.sh
LATEST_BACKUP=""
if [ -d "$HOME/.config/backups" ]; then
    LATEST_BACKUP="$(find "$HOME/.config/backups" -maxdepth 1 -type d -name 'hyprland-setup-*' | sort | tail -n1)"
fi

c_info "==> Removing hyprland-setup symlinks…"

for d in "${CONFIG_DIRS[@]}"; do
    target="$HOME/.config/$d"
    if [ -L "$target" ] && [ "$(readlink -f "$target")" = "$(readlink -f "$CONFIG_SRC/$d" 2>/dev/null || echo "$REPO_DIR/config/$d")" ]; then
        rm "$target"
        c_ok "    removed link ~/.config/$d"
        if [ -n "$LATEST_BACKUP" ] && [ -e "$LATEST_BACKUP/$d" ]; then
            mv "$LATEST_BACKUP/$d" "$target"
            c_ok "    restored previous ~/.config/$d from backup"
        fi
    elif [ -L "$target" ]; then
        rm "$target"
        c_ok "    removed link ~/.config/$d (not from this repo)"
    fi
done

for s in "${SCRIPTS[@]}"; do
    target="$HOME/.local/bin/$s"
    if [ -L "$target" ] && [[ "$(readlink -f "$target")" == "$REPO_DIR/scripts/"* ]]; then
        rm "$target"
        c_ok "    removed ~/.local/bin/$s"
    fi
done

if [ "$PURGE" -eq 1 ]; then
    c_info "==> Removing packages (sudo required)…"
    sudo pacman -Rns --noconfirm "${PACKAGES[@]}" || true
    c_ok "    packages removed (Plasma was never touched)"
fi

echo
c_ok "==> hyprland-setup uninstalled from your system."
echo    "    Your repo checkout at $REPO_DIR was left alone."
