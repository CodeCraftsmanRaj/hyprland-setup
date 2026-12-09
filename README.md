# ⚡ hyprland-setup

**A custom RGB-gaming-themed [Hyprland](https://hyprland.org) setup for Arch / EndeavourOS — designed to coexist with KDE Plasma so you can switch desktops at login. No dual boot, no risk to your current setup.**

Built for hybrid AMD + NVIDIA laptops, with one-command install, session switching, memory cleanup and VM teardown tools included.

---

## ✨ Features

| | |
|---|---|
| 🎨 **9 themes** | `SUPER + SHIFT + T` recolours bar, launcher, terminal, notifications, borders and lock screen, each with its own wallpaper |
| 🪟 **Glass modes** | `SUPER + O` frosted ⇄ clear, `SUPER + SHIFT + O` solid |
| ⚡ **Power modes** | Power Saver / Balanced / Performance from the bar or `SUPER + SHIFT + P` |
| 🎮 **RGB gaming theme** | Neon magenta / cyan / purple gradient borders, glow effects, animated workspace switcher, blurred layers |
| 🔀 **Coexists with KDE Plasma** | Installs as a *second session* — pick Hyprland or Plasma on the SDDM login screen (gear icon). Plasma is never touched. |
| 🟢 **NVIDIA-ready** | Pre-tuned env vars + cursor fixes for RTX 40-series on Wayland (AMD iGPU friendly too) |
| 🧹 **`memory-cleanup`** | Drops kernel caches, vacuums the journal, prunes package caches, TRIMs the SSD — reports RAM before/after |
| 🗑️ **`vm-teardown`** | Interactive libvirt VM deletion: destroy → undefine → wipe disks, plus orphaned-image scan and storage purge |
| 🔁 **`switch-session`** | Set the default session (Hyprland / Plasma / last-used) or launch it from a TTY |
| 🩺 **`hypr-doctor`** | One-command health check: packages, symlinks, config validity, NVIDIA modeset, portals |
| 📸 **`shot`** | Screenshot to clipboard + `~/Pictures/Screenshots` (region / screen / window) |
| 📦 **Lean** | ~15 packages, **official repos only, except the optional Zen browser**, no heavy widget frameworks |

## 🖼️ Look

Dark base, neon gradient accents, rounded corners, blur and glow — matching wallpaper included (`config/hypr/wallpaper.png`, generated with ImageMagick).

- **Bar (waybar):** glowing gradient clock, color-coded CPU/RAM/network/volume/battery, blinking low-battery states
- **Launcher (rofi):** icon grid with a profile panel
- **Notifications (mako):** magenta borders, red urgency glow
- **Lock (hyprlock):** blurred wallpaper, giant clock, neon input field
- **Terminal (kitty):** matching neon palette

---

## 🚀 Install (Arch / EndeavourOS)

```bash
git clone https://github.com/CodeCraftsmanRaj/hyprland-setup.git
cd hyprland-setup
./install.sh
```

That's it — one command. It installs packages (sudo), **backs up** any existing `~/.config/{hypr,waybar,rofi,mako,kitty}`, symlinks the repo configs in, and registers the session.

### Then switch desktops

1. **Log out** of Plasma (or reboot).
2. On the SDDM login screen click the **gear icon** (bottom-right).
3. Choose **Hyprland** → log in. SDDM remembers your choice — switching back to Plasma is the same gear icon.

Or manage the default session from the command line:

```bash
switch-session list        # show current + available sessions
switch-session hyprland    # default → Hyprland
switch-session plasma      # default → Plasma
switch-session auto         # back to "remember last used"
```

> From a TTY (`Ctrl+Alt+F3`) `switch-session hyprland` launches Hyprland directly.

---

## 🎹 Keybinds

| Bind | Action |
|---|---|
| `SUPER + Enter` | Terminal (kitty) |
| `SUPER + R` | App launcher (rofi): apps, run, files, windows |
| `SUPER + C` | Clipboard history |
| `SUPER + O` / `SUPER + SHIFT + O` | Glass frosted ⇄ clear / solid |
| `SUPER + SHIFT + T` / `SUPER + SHIFT + W` | Theme picker / next wallpaper |
| `SUPER + SHIFT + P` | Power mode |
| `SUPER + I` | Profile & quick settings (`profile-card avatar FILE` sets your picture) |
| `SUPER + E` | File manager (Dolphin) |
| `SUPER + B` | Browser (Zen, else Chrome/Firefox; `web default` makes Zen default) |
| `SUPER + Q` | Close window |
| `SUPER + SHIFT + Q` | Exit Hyprland (→ back to SDDM) |
| `SUPER + 1…9` | Switch workspace |
| `SUPER + SHIFT + 1…9` | Move window to workspace |
| `SUPER + ←↑↓→` | Move focus |
| `SUPER + Tab` / `SUPER + U` | Switch to previous window / urgent window |
| `SUPER + CTRL + ←↑↓→` | Resize active window |
| `SUPER + F` | Fullscreen |
| `SUPER + V` / `SUPER + ALT + P` | Toggle floating / pin floating window across workspaces |
| `SUPER + S` / `SUPER + ALT + S` | Toggle scratchpad / minimize window to scratchpad |
| `SUPER + J` | Toggle split (dwindle) |
| `SUPER + SHIFT + V` | Clipboard history (cliphist) |
| `SUPER + L` / `SUPER + Escape` | Lock screen (hyprlock) / Power menu |
| `SUPER + H` / `SUPER + /` | Searchable keybinds cheatsheet |
| `SUPER + W` | Fuzzy window switcher (all open windows) |
| `SUPER + G` | Toggle Game Mode (disable blur/animations for max FPS) |
| `SUPER + ALT + W` | Wallpaper switcher (`~/Pictures/Wallpapers`) |
| `SUPER + =` / `SUPER + .` | Quick calculator / Emoji picker (copies to clipboard) |
| `SUPER + SHIFT + B` / `SUPER + SHIFT + N` | Toggle Waybar / Do Not Disturb |
| `SUPER + SHIFT + R` | Reload Hyprland config |
| `Print` / `SHIFT + Print` / `ALT + Print` | Screenshot area / full screen / active window |
| `SUPER + SHIFT + M` | 🧹 **Run memory-cleanup** |
| `SUPER + SHIFT + X` | 🗑️ **Run vm-teardown** |
| `XF86*` | Volume / brightness / media keys |

---

## 🛠️ The tooling

### `memory-cleanup` — when RAM gets tight

```bash
memory-cleanup          # safe cleanup, asks before anything destructive
memory-cleanup --yes    # no prompts
memory-cleanup --deep   # also clears ~/.cache, Trash, recycles swap
```

Standard pass: drop page/dentry/inode caches → journal vacuumed to 150 MB → package cache pruned (keeps last 2 versions) → thumbnail/shader caches cleared → SSD TRIM. Prints a **before/after** RAM report + top 5 memory consumers.

### `vm-teardown` — delete VMs, reclaim disk

```bash
vm-teardown             # pick a VM from a list, double-confirmed delete
vm-teardown --all       # nuke every VM (type DELETE to confirm)
vm-teardown --orphans   # find .qcow2/.img files no VM uses, offer deletion
vm-teardown --purge     # wipe /var/lib/libvirt/{images,nvram,save,swaps}
```

Every destructive step requires explicit confirmation. Reports freed space at the end.

### `shot` — screenshots

```bash
shot area      # region → clipboard + ~/Pictures/Screenshots
shot screen    # full screen
shot window    # active window
```

---

## 📁 Structure

```
hyprland-setup/
├── install.sh              # one-command installer (backup + symlink + config check)
├── uninstall.sh            # restore backups (--purge removes packages)
├── CONTRIBUTING.md         # how to help improve this repo
├── packages.txt            # every package, annotated
├── config/
│   ├── hypr/               # hyprland.lua + hyprpaper/hyprlock/hypridle + wallpaper
│   ├── waybar/             # bar config + RGB theme
│   ├── rofi/               # launcher + menus
│   ├── mako/               # notifications
│   └── kitty/              # terminal
└── scripts/
    ├── memory-cleanup.sh   # → memory-cleanup
    ├── vm-teardown.sh      # → vm-teardown
    ├── switch-session.sh   # → switch-session
    ├── shot.sh             # → shot
    └── doctor.sh           # → hypr-doctor
```

Configs are **symlinked**, so you can `git pull` in this repo and re-run `./install.sh` to update, or edit files directly.

> **Note (Hyprland 0.57+):** the compositor config is **`hyprland.lua`** — Hyprland switched to a Lua-based config language. The old `hyprland.conf` format no longer loads (you'll get an empty desktop with no keybinds if you use it). Always validate changes with `Hyprland --verify-config`.

## 🩺 Troubleshooting

```bash
hypr-doctor        # checks everything: packages, links, config, NVIDIA, sessions
```

| Symptom | Fix |
|---|---|
| Empty desktop, no keybinds | Config not loaded → `Hyprland --verify-config` shows the parse error |
| "missing authentication agent / portal" | Log in again — our autostart starts polkit + portals; `hypr-doctor` verifies |
| Session won't start | Pick **Hyprland** (not *uwsm*) at the SDDM gear icon; check `hypr-doctor` |
| Stuck on a black screen after logout | `Ctrl+Alt+F3`, log in, `sudo systemctl restart sddm` |
| Want Plasma back | Log out → gear icon → Plasma. Nothing of Plasma was ever removed |

---

## ❓ FAQ

**Will this mess up my KDE Plasma setup?**
No. It only adds packages and symlinks config folders that Plasma doesn't use (`hypr`, `waybar`, `rofi`, `mako`, `kitty`). Existing configs are backed up to `~/.config/backups/hyprland-setup-*/` first. To undo: `./uninstall.sh`.

**How do I switch desktops?**
Log out → gear icon on the SDDM screen → pick Hyprland or Plasma. Or `switch-session hyprland|plasma`.

**Memory issues?**
Run `memory-cleanup --deep`. If the memory hogs are libvirt VMs, run `vm-teardown --all` to delete them and reclaim both RAM and disk.

**NVIDIA-specific notes**
`hyprland.lua` sets `AQ_DRM_NO_MODIFIERS`, `cursor.no_hardware_cursors = true`, and `opengl.nvidia_anti_flicker = true`. Kernel modeset must be `Y` (it is by default on EndeavourOS with the nvidia driver).

---

## 🧹 Uninstall

```bash
./uninstall.sh            # remove symlinks, restore your old configs
./uninstall.sh --purge    # also remove the installed packages
```

## 🤝 Contributing

**This repo is open for contributions** — see [CONTRIBUTING.md](CONTRIBUTING.md) for the workflow, ground rules (Lua config validation, no AUR, don't break KDE), and a list of good first issues. PRs welcome!

Quick contributor checks:

```bash
bash -n install.sh uninstall.sh scripts/*.sh   # shell syntax
Hyprland --verify-config                       # config validity
hypr-doctor                                    # full health check
```

## 📄 License

[MIT](LICENSE) — use it, fork it, rice it.

---
Made with ❤️ by **CodeCraftsmanRaj** — if it helped, star ⭐ the repo!
