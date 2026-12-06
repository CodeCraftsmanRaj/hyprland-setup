#!/usr/bin/env bash
#
# memory-cleanup — reclaim RAM / caches when the system feels sluggish.
#
#   memory-cleanup            interactive (asks before anything destructive)
#   memory-cleanup --yes      run the standard cleanup without prompts
#   memory-cleanup --deep     also clear user caches, trash and recycle swap
#
# Standard cleanup (safe, non-destructive):
#   • sync + drop pagecache / dentries / inodes
#   • vacuum systemd journal down to 150 MB
#   • prune package cache to the 2 most recent versions
#   • clear thumbnail + mesa shader caches
#   • TRIM SSD blocks (fstrim)
#
set -euo pipefail

ASSUME_YES=0
DEEP=0
for arg in "$@"; do
    case "$arg" in
        -y|--yes) ASSUME_YES=1 ;;
        --deep)    DEEP=1 ;;
        -h|--help) awk 'NR>1 && /^#/{sub(/^# ?/,""); print; next} NR>1 && !/^#/{exit}' "$0"; exit 0 ;;
        *) echo "unknown option: $arg (see --help)"; exit 1 ;;
    esac
done

c_ok()   { printf '\033[1;32m%s\033[0m\n' "$*"; }
c_info() { printf '\033[1;36m%s\033[0m\n' "$*"; }
c_warn() { printf '\033[1;33m%s\033[0m\n' "$*"; }

confirm() {
    [ "$ASSUME_YES" -eq 1 ] && return 0
    read -r -p "$1 [y/N] " reply
    [[ "$reply" =~ ^[Yy] ]]
}

mem_summary() {
    echo
    free -h | awk '
        NR==1 {printf "  %-8s %8s %8s %8s %8s\n","","total","used","free","avail"}
        /^Mem:/ {printf "  %-8s %8s %8s %8s %8s\n","RAM",$2,$3,$4,$7}
        /^Swap:/ {printf "  %-8s %8s %8s %8s %8s\n","Swap",$2,$3,$4,"-"}'
    echo
    # top 5 memory consumers
    ps axo rss,comm --sort=-rss | head -6 | awk '{printf "  %6.1f MB  %s\n", $1/1024, $2}'
    echo
}

c_info "=== BEFORE ==="
mem_summary

command -v sudo >/dev/null || { echo "sudo required"; exit 1; }
sudo -v || exit 1

# ── 1. drop kernel caches ─────────────────────────────────────────────────────
c_info "==> Dropping kernel page/dentry/inode caches…"
sync
echo 3 | sudo tee /proc/sys/vm/drop_caches >/dev/null
c_ok "    done"

# ── 2. systemd journal ───────────────────────────────────────────────────────
if command -v journalctl >/dev/null; then
    c_info "==> Vacuuming systemd journal to 150M…"
    sudo journalctl --vacuum-size=150M >/dev/null 2>&1 || true
    c_ok "    journal now: $(journalctl --disk-usage 2>/dev/null | awk '{print $NF}')"
fi

# ── 3. package cache ─────────────────────────────────────────────────────────
if command -v paccache >/dev/null; then
    c_info "==> Pruning package cache (keeping last 2 versions)…"
    sudo paccache -rk2 >/dev/null 2>&1 || true
elif confirm "    paccache missing — run 'sudo pacman -Sc' to clear ALL cached packages?"; then
    sudo pacman -Sc --noconfirm >/dev/null 2>&1 || true
fi

# ── 4. user caches ────────────────────────────────────────────────────────────
c_info "==> Clearing thumbnail + shader caches…"
rm -rf "${HOME}/.cache/thumbnails/"* 2>/dev/null || true
rm -rf "${HOME}/.cache/mesa_shader_cache" 2>/dev/null || true
rm -rf "${HOME}/.cache/mesa_shader_cache_vec" 2>/dev/null || true
c_ok "    done"

if [ "$DEEP" -eq 1 ]; then
    c_warn "==> DEEP: this also empties ~/.cache and the Trash."
    if confirm "    Continue?"; then
        find "${HOME}/.cache" -mindepth 1 -delete 2>/dev/null || true
        gio trash --empty 2>/dev/null || rm -rf "${HOME}/.local/share/Trash/"* 2>/dev/null || true
        c_ok "    ~/.cache and Trash emptied"
    fi
    if confirm "    Recycle swap (swapoff/swapon — RAM must be free enough)?"; then
        sudo swapoff -a && sudo swapon -a
        c_ok "    swap recycled"
    fi
fi

# ── 5. SSD TRIM ──────────────────────────────────────────────────────────────
if command -v fstrim >/dev/null; then
    c_info "==> TRIMming SSD blocks…"
    sudo fstrim -av >/dev/null 2>&1 || true
fi

c_info "=== AFTER ==="
mem_summary
c_ok "Cleanup complete."
