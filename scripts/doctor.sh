#!/usr/bin/env bash
#
# hypr-doctor — one-command health check for hyprland-setup
# Run from any terminal (KDE or Hyprland) if something looks wrong.
#
set -uo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PASS=0; FAIL=0; WARN=0

ok()   { printf '  \033[1;32m✓\033[0m %s\n' "$1"; PASS=$((PASS+1)); }
bad()  { printf '  \033[1;31m✗\033[0m %s\n' "$1"; FAIL=$((FAIL+1)); }
warn() { printf '  \033[1;33m!\033[0m %s\n' "$1"; WARN=$((WARN+1)); }

echo "══ hypr-doctor ════════════════════════════════════════"

# 1. packages
echo "Packages:"
for p in hyprland waybar rofi mako kitty hyprpaper hyprlock hypridle \
         xdg-desktop-portal-hyprland grim slurp wl-clipboard cliphist; do
    if pacman -Q "$p" >/dev/null 2>&1; then ok "$p"; else bad "$p missing  →  sudo pacman -S $p"; fi
done

# 2. config symlinks
echo "Config links:"
for d in hypr waybar rofi mako kitty; do
    t="$HOME/.config/$d"
    if [ -L "$t" ] && [ -e "$t" ]; then ok "~/.config/$d → $(readlink "$t")"
    elif [ -e "$t" ]; then warn "~/.config/$d exists but is NOT linked to the repo"
    else bad "~/.config/$d missing  →  run ~/hyprland-setup/install.sh"; fi
done

# 3. config file + syntax
echo "Config validity:"
if [ -f "$HOME/.config/hypr/hyprland.lua" ]; then
    ok "hyprland.lua found"
    out="$(Hyprland --verify-config 2>&1 | tail -1)"
    if [ "$out" = "config ok" ]; then ok "Hyprland --verify-config: config ok"
    else bad "config error: $out"; fi
else
    bad "hyprland.lua missing (Hyprland 0.57+ needs ~/.config/hypr/hyprland.lua)"
fi

# 4. session registration
echo "Session:"
if [ -f /usr/share/wayland-sessions/hyprland.desktop ]; then
    ok "hyprland.desktop registered (SDDM will list it)"
else
    bad "/usr/share/wayland-sessions/hyprland.desktop missing"
fi

# 5. helper scripts
echo "Tools:"
for s in memory-cleanup vm-teardown switch-session shot theme glass powermode launcher; do
    if command -v "$s" >/dev/null 2>&1; then ok "$s in PATH"; else bad "$s not in ~/.local/bin"; fi
done

# 6. graphics / NVIDIA
echo "Graphics:"
if ls /dev/dri/card* >/dev/null 2>&1; then ok "DRM device present: $(ls /dev/dri/card* | tr '\n' ' ')"
else bad "no /dev/dri/card* (GPU driver not loaded?)"; fi
m="$(cat /sys/module/nvidia_drm/parameters/modeset 2>/dev/null || echo n/a)"
case "$m" in Y|y|1) ok "nvidia_drm modeset=$m" ;; n/a) warn "no nvidia_drm module (AMD-only?)" ;; *) bad "nvidia_drm modeset=$m (should be Y)";; esac

# 7. portals (only meaningful inside a wayland session)
if [ -n "${WAYLAND_DISPLAY:-}" ]; then
    echo "Session services:"
    systemctl --user is-active xdg-desktop-portal-hyprland.service >/dev/null 2>&1 \
        && ok "xdg-desktop-portal-hyprland running" \
        || warn "xdg-desktop-portal-hyprland not running (starts on next Hyprland boot)"
    pgrep -f "polkit-kde-authentication-agent-1" >/dev/null && ok "polkit agent running" \
        || warn "polkit agent not running"
    pgrep -x waybar >/dev/null && ok "waybar running" || warn "waybar not running"
fi

echo "════════════════════════════════════════════════════════"
printf '  \033[1;32m%d passed\033[0m · \033[1;33m%d warnings\033[0m · \033[1;31m%d failed\033[0m\n' "$PASS" "$WARN" "$FAIL"
[ "$FAIL" -eq 0 ] && echo "  Your setup looks healthy 🎮" || echo "  Fix the ✗ items above, then re-run hypr-doctor"
exit "$FAIL"
