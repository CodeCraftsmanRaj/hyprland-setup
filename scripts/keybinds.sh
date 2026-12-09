#!/usr/bin/env bash
#
# keybinds — searchable Rofi cheatsheet of Hyprland shortcuts (JaKooLit-inspired)
#
set -euo pipefail

pkill -x rofi && exit 0 || true

cat <<'EOF' | rofi -dmenu -i -p 'Keybinds' -theme list -theme-str 'window { width: 760px; }' >/dev/null || true
SUPER + Return          Open terminal (Kitty)
SUPER + R               App launcher (Rofi)
SUPER + E               File manager (Dolphin)
SUPER + B               Browser (Zen, else Chrome)
SUPER + W               Window switcher (all open windows)
SUPER + H / SUPER + /   Show this keybinds cheatsheet
SUPER + Q               Close active window
SUPER + M / SHIFT+Q     Exit Hyprland (back to SDDM)
SUPER + L               Lock screen (Hyprlock)
SUPER + Escape          Power menu (Lock / Logout / Suspend / Reboot / Shutdown)
SUPER + F               Fullscreen
SUPER + V               Toggle floating
SUPER + ALT + P         Pin floating window across workspaces
SUPER + P               Pseudotile
SUPER + J               Toggle split (dwindle)
SUPER + T               Toggle window group
SUPER + Tab             Focus previous window
SUPER + U               Focus urgent / previous window
SUPER + ←/↑/↓/→         Move focus
SUPER + CTRL + ←/↑/↓/→  Resize active window
SUPER + 1..9            Switch to workspace 1..9
SUPER + SHIFT + 1..9    Move window to workspace 1..9
SUPER + SHIFT + ←/→     Move window to prev/next workspace
SUPER + S               Toggle scratchpad (minimized windows)
SUPER + ALT + S / -     Minimize window to scratchpad
SUPER + SHIFT + V       Clipboard history (also SUPER + C)
SUPER + .               Emoji & symbol picker (copies to clipboard)
SUPER + SHIFT + N       Toggle Do Not Disturb (Mako)
SUPER + G               Toggle Game Mode (disable blur/animations for max FPS)
SUPER + ALT + W         Wallpaper picker
SUPER + SHIFT + W       Next wallpaper
SUPER + SHIFT + T       Theme picker
SUPER + O               Glass: frosted / clear
SUPER + SHIFT + O       Glass: solid
SUPER + SHIFT + P       Power mode (saver / balanced / performance)
SUPER + I               Profile & quick settings
SUPER + =               Quick calculator (copies result to clipboard)
SUPER + SHIFT + R       Reload Hyprland config
ALT + Print             Screenshot (active window)
SUPER + SHIFT + B       Toggle / reload Waybar
Print / SUPER+SHIFT+S   Screenshot (region)
SHIFT + Print           Screenshot (full screen)
SUPER + SHIFT + M       Run memory-cleanup
SUPER + SHIFT + X       Run vm-teardown
EOF
