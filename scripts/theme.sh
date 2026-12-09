#!/usr/bin/env bash
#
# theme — one palette for Hyprland, Waybar, Rofi, Kitty, Mako and Hyprlock
#   theme             pick a theme (Rofi)
#   theme set NAME    apply a theme by name
#   theme apply       re-generate colours and reload (used by `glass`)
#   theme init        generate colour files only (used at login / install)
#   theme list
#
set -euo pipefail

SELF_DIR="$(dirname -- "$(readlink -f -- "$0")")"
CFG="$HOME/.config"
THEMES="$CFG/hypr/themes"
STATE="$HOME/.local/state/hyprsetup"
mkdir -p "$STATE"

current_theme() { cat "$STATE/theme" 2>/dev/null || echo neon; }
current_glass() { cat "$STATE/glass" 2>/dev/null || echo frosted; }

hexa() {   # hexa RRGGBB 0.NN → #RRGGBBAA
    printf '#%s%02x' "$1" "$(awk -v a="$2" 'BEGIN { printf "%d", a * 255 + 0.5 }')"
}

generate() {
    local name file glass
    name="$(current_theme)"
    file="$THEMES/$name.theme"
    [ -f "$file" ] || { name=neon; file="$THEMES/neon.theme"; }
    # shellcheck disable=SC1090
    source "$file"
    glass="$(current_glass)"

    # bar  menu  terminal  active/inactive window  blur  size  passes
    local bar menu term act inact blur size passes
    case "$glass" in
        clear)  bar=0.30; menu=0.62; term=0.32; act=0.86; inact=0.78; blur=false; size=2; passes=1 ;;
        solid)  bar=0.96; menu=0.97; term=1.0;  act=1.0;  inact=1.0;  blur=false; size=2; passes=1 ;;
        *)      bar=0.70; menu=0.74; term=0.74; act=0.95; inact=0.89; blur=true;  size=8; passes=3 ;;
    esac

    cat > "$CFG/waybar/colors.css" <<CSS
@define-color bar_bg alpha(#$BG, $bar);
@define-color bg #$BG;
@define-color bg_alt #$BG_ALT;
@define-color fg #$FG;
@define-color muted #$MUTED;
@define-color accent #$ACCENT;
@define-color accent2 #$ACCENT2;
@define-color accent3 #$ACCENT3;
@define-color ok #$OK;
@define-color warn #$WARN;
@define-color err #$ERR;
CSS

    cat > "$CFG/rofi/colors.rasi" <<RASI
* {
    bg:      $(hexa "$BG" "$menu");
    bg-alt:  $(hexa "$BG_ALT" 0.60);
    bg-solid: #$BG;
    fg:      #$FG;
    muted:   #$MUTED;
    accent:  #$ACCENT;
    accent2: #$ACCENT2;
    line:    $(hexa "$ACCENT" 0.35);
}
RASI

    cat > "$CFG/kitty/colors.conf" <<KITTY
background_opacity $term
background #$BG
foreground #$FG
cursor #$ACCENT
cursor_text_color #$BG
selection_background #$ACCENT3
selection_foreground #$BG
url_color #$ACCENT
active_tab_background #$ACCENT2
active_tab_foreground #$BG
inactive_tab_background #$BG_ALT
inactive_tab_foreground #$MUTED
tab_bar_background #$BG
active_border_color #$ACCENT2
inactive_border_color #$BG_ALT
color0  #$BG_ALT
color8  #$MUTED
color1  #$ERR
color9  #$ERR
color2  #$OK
color10 #$OK
color3  #$WARN
color11 #$WARN
color4  #$ACCENT
color12 #$ACCENT
color5  #$ACCENT3
color13 #$ACCENT2
color6  #$ACCENT
color14 #$ACCENT
color7  #$FG
color15 #ffffff
KITTY

    cat > "$CFG/mako/colors" <<MAKO
background-color=$(hexa "$BG" "$menu")
text-color=#$FG
border-color=#$ACCENT
progress-color=over $(hexa "$ACCENT" 0.25)
MAKO

    local wall avatar
    wall="$(cat "$CFG/hypr/current-wallpaper.local" 2>/dev/null || true)"
    [ -f "$wall" ] || wall="$CFG/hypr/wallpapers/$WALLPAPER"
    avatar="$STATE/avatar.png"
    [ -f "$avatar" ] || avatar="$CFG/hypr/avatar-default.png"
    cat > "$CFG/hypr/colors.conf" <<LOCK
\$wallpaper = $wall
\$avatar = $avatar
\$fg = rgba(${FG}f2)
\$bg = rgba(${BG}a6)
\$accent = rgba(${ACCENT}d9)
\$accent2 = rgba(${ACCENT2}e6)
\$accent3 = rgba(${ACCENT3}d9)
\$ok = rgba(${OK}d9)
\$err = rgba(${ERR}f2)
LOCK

    cat > "$STATE/look.lua" <<LUA
return {
    active_border    = { "rgba(${ACCENT2}ff)", "rgba(${ACCENT}ff)", "rgba(${ACCENT3}ff)" },
    inactive_border  = "rgba(${BG_ALT}aa)",
    active_opacity   = $act,
    inactive_opacity = $inact,
    blur             = $blur,
    blur_size        = $size,
    blur_passes      = $passes,
}
LUA
}

reload_all() {
    hyprctl reload >/dev/null 2>&1 || true
    pkill -USR2 -x waybar 2>/dev/null || true
    pkill -USR1 -x kitty 2>/dev/null || true
    makoctl reload >/dev/null 2>&1 || true
}

set_theme() {
    local name="$1"
    [ -f "$THEMES/$name.theme" ] || { echo "unknown theme: $name" >&2; exit 1; }
    echo "$name" > "$STATE/theme"
    # each theme brings its own wallpaper
    local wall
    wall="$(. "$THEMES/$name.theme"; echo "$CFG/hypr/wallpapers/$WALLPAPER")"
    if [ -f "$wall" ]; then
        "$SELF_DIR/wallpaper.sh" set "$wall" >/dev/null 2>&1 || true
    fi
    generate
    reload_all
}

pick() {
    pkill -x rofi && exit 0
    local ids=() rows="" f id title
    for f in "$THEMES"/*.theme; do
        id="$(basename "$f" .theme)"
        title="$(. "$f"; echo "$TITLE")"
        ids+=("$id")
        rows+="$title"$'\\0icon\\x1f'"$CFG/hypr/wallpapers/$id.jpg"$'\n'
    done
    local i
    i="$(printf '%b' "$rows" | rofi -dmenu -i -p 'Theme' -format i -show-icons -theme grid)" || exit 0
    [ -n "$i" ] || exit 0
    set_theme "${ids[$i]}"
}

case "${1:-pick}" in
    pick)  pick ;;
    set)   set_theme "${2:?usage: theme set NAME}" ;;
    apply) generate; reload_all ;;
    init)  generate ;;
    list)  for f in "$THEMES"/*.theme; do basename "$f" .theme; done ;;
    *)     echo "usage: theme [pick|set NAME|apply|init|list]" >&2; exit 1 ;;
esac
