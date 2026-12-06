# Contributing to hyprland-setup

Thanks for helping improve this setup! 🎮 The goal: a **working, good-looking Hyprland base** anyone on Arch/EndeavourOS can install in one command, without breaking their existing desktop.

## Quick start

```bash
git clone https://github.com/CodeCraftsmanRaj/hyprland-setup.git
cd hyprland-setup
./install.sh          # safe: backs up existing configs first
hypr-doctor           # verify everything is healthy
```

## Ground rules

1. **Hyprland 0.57+ uses a Lua config.** The compositor config is `config/hypr/hyprland.lua` — *not* the old `key = value` format. Validate any change with:
   ```bash
   Hyprland --verify-config
   ```
   A PR with a config that fails verification will be rejected.
2. **Never break KDE coexistence.** We only add packages and symlink `hypr`, `waybar`, `wofi`, `mako`, `kitty`. Don't touch Plasma configs, SDDM config, or system services.
3. **Official repos only.** No AUR packages in `packages.txt` / `install.sh` — they break reproducibility for other users.
4. **Every package must exist** — verify with `pacman -Si <pkg>` before adding it (we got burned by `networkmanager-applet` vs `network-manager-applet`).
5. **Destructive scripts must confirm.** Anything that deletes files/VMs needs an interactive confirmation (or a `--yes` flag).

## How to contribute

1. Fork the repo and create a branch: `git checkout -b fix/short-description`
2. Make your change, keep the style of the surrounding files
3. Test:
   - `bash -n scripts/*.sh install.sh uninstall.sh` (syntax)
   - `Hyprland --verify-config` (config)
   - Actually boot the session and check keybinds + bar
   - `hypr-doctor` should report 0 failures
4. Open a PR with a short description of *what* changed and *why*, plus a screenshot if it's visual

## Good first issues

- 🖼️ More wallpapers (drop a PNG in `config/hypr/`, keep it < 1 MB, tell us the source/license)
- 🎨 Theme variants (light theme, alternate accent colors as separate files)
- 📦 Optional extras behind a flag: `thunar`, `btop`, `fastfetch`, notification sounds
- 🧪 Test on other hardware: AMD-only, Intel, multi-monitor, 144 Hz
- 📝 Docs: FAQ entries, screenshots of the actual session, translations

## Reporting bugs

Open an issue and include:

- `hypr-doctor` output
- `Hyprland --verify-config` output
- The last ~50 lines of the Hyprland log (`~/.local/share/hypr/<instance>/hyprland.log`)
- GPU + driver (`lspci -k | grep -A3 VGA`, `nvidia-smi` if applicable)
- What you expected vs what happened

## Local file map

```
config/hypr/hyprland.lua   ← the compositor config (Lua!)
config/waybar/             ← bar (JSONC + CSS)
config/wofi/  mako/ kitty/ ← launcher, notifications, terminal
scripts/                   ← memory-cleanup, vm-teardown, switch-session, shot, doctor
install.sh / uninstall.sh  ← setup + rollback
```

Questions? Open a discussion or an issue — happy to pair on it.
