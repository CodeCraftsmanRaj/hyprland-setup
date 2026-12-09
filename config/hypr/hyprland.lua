-- ═══════════════════════════════════════════════════════════════
--  hyprland-setup :: hyprland.lua  (themed glass edition)
--  Hyprland 0.57+ Lua config — https://wiki.hypr.land/configuring/
--  Tested with NVIDIA RTX 40-series + AMD iGPU hybrid laptops.
--  Validate any change with:  Hyprland --verify-config
-- ═══════════════════════════════════════════════════════════════

local home      = os.getenv("HOME")
local terminal  = "kitty"
local fileMgr   = "dolphin"
local scripts   = home .. "/.local/bin"
local repo_bin  = home .. "/hyprland-setup/scripts"

local function script_cmd(name, args)
    local suffix = args and (" " .. args) or ""
    return string.format("sh -c 'if [ -x \"%s/%s\" ]; then exec \"%s/%s\"%s; else exec \"%s/%s.sh\"%s; fi'",
        scripts, name, scripts, name, suffix, repo_bin, name, suffix)
end

local mainMod = "SUPER"

-- colours + glass mode, written by the `theme` and `glass` scripts
local look = {
    active_border    = { "rgba(ff2d95ff)", "rgba(00e5ffff)", "rgba(b537ffff)" },
    inactive_border  = "rgba(151527ff)",
    active_opacity   = 0.95,
    inactive_opacity = 0.89,
    blur             = true,
    blur_size        = 8,
    blur_passes      = 3,
}
local ok, saved = pcall(dofile, home .. "/.local/state/hyprsetup/look.lua")
if ok and type(saved) == "table" then
    for k, v in pairs(saved) do look[k] = v end
end

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- ── Environment (NVIDIA / Wayland / Qt / Electron) ────────────────
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- NVIDIA (hybrid AMD iGPU + NVIDIA dGPU: do not force GBM_BACKEND/GLX globally,
-- as it crashes EGL/Wayland apps like kitty when the display is on the AMD iGPU)
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
hl.env("AQ_DRM_NO_MODIFIERS", "1")

-- toolkit defaults
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("SDL_VIDEODRIVER", "wayland")

-- ── Autostart ─────────────────────────────────────────────────────
hl.on("hyprland.start", function ()
    -- dbus/systemd session env (needed by portals + polkit)
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP DISPLAY")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP DISPLAY")

    -- authentication agent + portals
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
    hl.exec_cmd("systemctl --user start xdg-desktop-portal-hyprland.service")
    hl.exec_cmd("systemctl --user start xdg-desktop-portal.service")

    -- desktop shell (colour files are generated first, then the bar and notifications)
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd(script_cmd("wallpaper", "restore"))
    hl.exec_cmd("sh -c '\"$HOME/.local/bin/theme\" init; mako & sleep 0.4; exec waybar'")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("nm-applet --indicator")

    -- clipboard history
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)

-- ── Look and feel (RGB gaming) ───────────────────────────────────
hl.config({
    general = {
        gaps_in           = 4,
        gaps_out          = 8,
        border_size       = 2,
        col = {
            active_border   = { colors = look.active_border, angle = 45 },
            inactive_border = look.inactive_border,
        },
        layout          = "dwindle",
        resize_on_border = true,
        allow_tearing    = false,
    },

    decoration = {
        rounding         = 14,
        active_opacity   = look.active_opacity,
        inactive_opacity = look.inactive_opacity,

        shadow = {
            enabled      = true,
            range        = 20,
            render_power = 3,
            color        = 0x00000099,
        },

        blur = {
            enabled           = look.blur,
            size              = look.blur_size,
            passes            = look.blur_passes,
            vibrancy          = 0.35,
            vibrancy_darkness = 0.25,
            noise             = 0.015,
            contrast          = 1.05,
            brightness        = 0.95,
            new_optimizations = true,
        },
    },

    animations = {
        enabled = true,
    },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        accel_profile = "flat",

        touchpad = {
            natural_scroll      = true,
            tap_to_click        = true,
            disable_while_typing = true,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        disable_hyprland_logo    = true,
        force_default_wallpaper  = 0,
        focus_on_activate        = true,
        mouse_move_enables_dpms  = true,
        key_press_enables_dpms   = true,
        animate_mouse_windowdragging = true,
    },

    cursor = {
        no_hardware_cursors = true,   -- NVIDIA fix
        inactive_timeout    = 5,
    },

    xwayland = {
        force_zero_scaling = false,
    },

    opengl = {
        nvidia_anti_flicker = true,
    },
})

-- ── Animations (RGB feel) ────────────────────────────────────────
hl.curve("rgbPulse",  { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.0} } })
hl.curve("smoothOut", { type = "bezier", points = { {0.36, 0}, {0.66, -0.56} } })
hl.curve("smoothIn",  { type = "bezier", points = { {0.25, 1}, {0.5, 1} } })

hl.animation({ leaf = "windows",    enabled = true, speed = 4.0, bezier = "smoothOut" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4.0, bezier = "smoothOut", style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 4.0, bezier = "smoothIn",  style = "popin 85%" })
hl.animation({ leaf = "border",      enabled = true, speed = 5.4, bezier = "rgbPulse" })
hl.animation({ leaf = "fade",        enabled = true, speed = 3.0, bezier = "smoothOut" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.0, bezier = "smoothIn" })

-- 3-finger swipe between workspaces (laptops)
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

-- ── Window & layer rules ─────────────────────────────────────────
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "float-dialogs",
    match = { title = "^(Open File|Save File|File Upload|Open Folder).*$" },
    float = true,
})

hl.window_rule({
    name   = "float-pavucontrol",
    match  = { class = "^(pavucontrol|org\\.pulseaudio\\.pavucontrol)$" },
    float  = true,
    size   = { 780, 500 },
    center = true,
})

hl.window_rule({
    name   = "float-network-editor",
    match  = { class = "^nm-connection-editor$" },
    float  = true,
    size   = { 700, 480 },
    center = true,
})

hl.window_rule({
    name   = "float-blueman",
    match  = { class = "^blueman-manager$" },
    float  = true,
    size   = { 700, 480 },
    center = true,
})

hl.window_rule({
    name   = "float-portals",
    match  = { class = "^(xdg-desktop-portal-gtk|org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde)$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name    = "opaque-browsers-media",
    match   = { class = "^(google-chrome|Google-chrome|chromium|firefox|zen|zen-browser|app\\.zen_browser\\.zen|brave-browser|[Ss]potify|code|mpv|vlc)$" },
    opacity = "1.0 override 1.0 override 1.0 override",
    no_blur = true,
})

-- kitty draws its own transparency (background only), so text stays sharp
hl.window_rule({
    name    = "kitty-own-opacity",
    match   = { class = "^kitty$" },
    opacity = "1.0 override 1.0 override 1.0 override",
})

hl.window_rule({
    name   = "pip-window",
    match  = { title = "^Picture-in-Picture$" },
    float  = true,
    pin    = true,
    size   = { 480, 270 },
})

-- blur + dim the bar / launcher layers
hl.layer_rule({
    name  = "blur-waybar",
    match = { namespace = "^waybar$" },
    blur  = true,
    ignore_alpha = 0.2,
})

hl.layer_rule({
    name  = "blur-rofi",
    match = { namespace = "^rofi$" },
    blur  = true,
    ignore_alpha = 0.3,
})

hl.layer_rule({
    name  = "blur-mako",
    match = { namespace = "^notifications$" },
    blur  = true,
})

-- ── Keybinds ─────────────────────────────────────────────────────

-- apps
hl.bind(mainMod .. " + Return",  hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E",       hl.dsp.exec_cmd(fileMgr))
hl.bind(mainMod .. " + R",       hl.dsp.exec_cmd(script_cmd("launcher")))
hl.bind(mainMod .. " + B",       hl.dsp.exec_cmd(script_cmd("web")))

-- window management
hl.bind(mainMod .. " + Q",            hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q",    hl.dsp.exec_cmd(script_cmd("powermenu", "logout")))
hl.bind(mainMod .. " + M",            hl.dsp.exec_cmd(script_cmd("powermenu", "logout")))
hl.bind(mainMod .. " + V",            hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + ALT + P",      hl.dsp.window.pin())
hl.bind(mainMod .. " + F",            hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + P",            hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J",            hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + T",            hl.dsp.group.toggle())

-- clipboard history & emoji picker
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd(script_cmd("clipboard")))
hl.bind(mainMod .. " + C",         hl.dsp.exec_cmd(script_cmd("clipboard")))
hl.bind(mainMod .. " + period",    hl.dsp.exec_cmd(script_cmd("emoji")))

-- scratchpad / minimize
hl.bind(mainMod .. " + S",       hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + ALT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(mainMod .. " + minus",   hl.dsp.window.move({ workspace = "special:magic" }))

-- lock screen, power menu, cheatsheet, gamemode, switcher & notifications
hl.bind(mainMod .. " + L",         hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + Escape",    hl.dsp.exec_cmd(script_cmd("powermenu")))
hl.bind(mainMod .. " + H",         hl.dsp.exec_cmd(script_cmd("keybinds")))
hl.bind(mainMod .. " + slash",     hl.dsp.exec_cmd(script_cmd("keybinds")))
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd(script_cmd("window-switcher")))
hl.bind(mainMod .. " + G",         hl.dsp.exec_cmd(script_cmd("gamemode")))
hl.bind(mainMod .. " + ALT + W",   hl.dsp.exec_cmd(script_cmd("wallpaper")))
hl.bind(mainMod .. " + equal",     hl.dsp.exec_cmd(script_cmd("calc")))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("sh -c 'hyprctl reload && notify-send -u low Hyprland \"Config reloaded\"'"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd("sh -c 'pkill -x waybar || waybar &'"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("makoctl mode -t do-not-disturb"))

-- looks, power & profile
hl.bind(mainMod .. " + O",         hl.dsp.exec_cmd(script_cmd("glass", "toggle")))
hl.bind(mainMod .. " + SHIFT + O", hl.dsp.exec_cmd(script_cmd("glass", "solid")))
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd(script_cmd("theme")))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(script_cmd("wallpaper", "next")))
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd(script_cmd("powermode")))
hl.bind(mainMod .. " + I",         hl.dsp.exec_cmd(script_cmd("profile-card")))

-- screenshots
hl.bind("Print",                   hl.dsp.exec_cmd(scripts .. "/shot area"))
hl.bind("SHIFT + Print",           hl.dsp.exec_cmd(scripts .. "/shot screen"))
hl.bind("ALT + Print",             hl.dsp.exec_cmd(scripts .. "/shot window"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(scripts .. "/shot area"))

-- tools (in a terminal: they need sudo prompts)
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd(terminal .. " -e " .. scripts .. "/memory-cleanup"))
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.exec_cmd(terminal .. " -e " .. scripts .. "/vm-teardown"))

-- move focus
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + Tab",   hl.dsp.focus({ last = true }))
hl.bind(mainMod .. " + U",     hl.dsp.focus({ urgent_or_last = true }))

-- resize active window
hl.bind(mainMod .. " + CTRL + left",  hl.dsp.window.resize({ x = -40, y = 0,   relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + right", hl.dsp.window.resize({ x = 40,  y = 0,   relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + up",    hl.dsp.window.resize({ x = 0,   y = -40, relative = true }), { repeating = true })
hl.bind(mainMod .. " + CTRL + down",  hl.dsp.window.resize({ x = 0,   y = 40,  relative = true }), { repeating = true })

-- move window to monitor / workspace
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.move({ workspace = "e-1" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ workspace = "e+1" }))

-- workspaces 1-9
for i = 1, 9 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- mouse binds
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- volume / brightness / media (work on lock screen too, with Mako OSD)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(script_cmd("osd", "vol up")),      { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(script_cmd("osd", "vol down")),    { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(script_cmd("osd", "vol mute")),    { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(script_cmd("osd", "vol mic")),     { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(script_cmd("osd", "bright up")),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(script_cmd("osd", "bright down")), { locked = true, repeating = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
