#!/usr/bin/env bash
#
# vm-teardown — delete libvirt VMs and reclaim disk space.
#
#   vm-teardown              interactive: pick a VM to destroy + delete
#   vm-teardown --all        nuke EVERYTHING (double confirmation)
#   vm-teardown --orphans    delete disk images (.qcow2/.img/…) not used by any VM
#   vm-teardown --purge      wipe /var/lib/libvirt images + nvram + logs (sudo)
#
# Every destructive step asks first. Nothing is deleted without confirmation.
#
set -euo pipefail

c_ok()    { printf '\033[1;32m%s\033[0m\n' "$*"; }
c_info()  { printf '\033[1;36m%s\033[0m\n' "$*"; }
c_warn()  { printf '\033[1;33m%s\033[0m\n' "$*"; }
c_err()   { printf '\033[1;31m%s\033[0m\n' "$*" >&2; }

confirm() {   # confirm "question"  → 0 if yes
    read -r -p "$1 [y/N] " reply
    [[ "$reply" =~ ^[Yy] ]]
}

human() {     # human <bytes>
    numfmt --to=iec --suffix=B "$1" 2>/dev/null || echo "$1 B"
}

DISK_DIRS=("$HOME/VMs" "$HOME/VirtualBox VMs" "$HOME/Virtual machines" "/var/lib/libvirt/images")

# ── VM deletion core ────────────────────────────────────────────────────────
delete_vm() {   # delete_vm <name>
    local name="$1"
    local sources=()

    c_warn "── Deleting VM: $name"

    # collect disk images first (needed before undefine)
    if command -v virsh >/dev/null 2>&1; then
        while read -r _ src; do
            [ -n "$src" ] && [ "$src" != "-" ] && sources+=("$src")
        done < <(virsh domblklist "$name" --details 2>/dev/null | awk 'NR>2 && $3!="-" {print $1, $3}')
        # also catch disks listed via dumpxml (covers extra controllers)
        while read -r f; do
            sources+=("$f")
        done < <(virsh dumpxml --inactive "$name" 2>/dev/null | grep -oE 'file=[^ ,"]+' | cut -d= -f2- | sed 's/"//g')
    fi

    # stop it if running
    if command -v virsh >/dev/null 2>&1; then
        state="$(virsh domstate "$name" 2>/dev/null || echo "")"
        if [ -n "$state" ] && [ "$state" != "shut off" ]; then
            c_warn "   state: $state → force stopping (virsh destroy)"
            virsh destroy "$name" >/dev/null 2>&1 || true
        fi

        # undefine (removes pool-registered storage where possible)
        virsh undefine "$name" --remove-all-storage --snapshots-metadata --managed-save >/dev/null 2>&1 \
            || virsh undefine "$name" --remove-all-storage >/dev/null 2>&1 \
            || virsh undefine "$name" --snapshots-metadata >/dev/null 2>&1 \
            || virsh undefine "$name" >/dev/null 2>&1 \
            || c_warn "   could not undefine via virsh (continuing with file removal)"
    fi

    # remove remaining image files (paths may contain spaces → read line-by-line)
    local freed=0 path size
    local unique
    unique="$(printf '%s\n' "${sources[@]:-}" | sort -u)"
    while IFS= read -r path; do
        [ -n "$path" ] && [ -f "$path" ] || continue
        size="$(stat -c%s "$path")"
        confirm "   delete image $path ($(human "$size"))?" || continue
        rm -f "$path" && freed=$((freed + size))
        c_ok "   deleted $path"
    done <<<"$unique"

    # leftover NVRAM / snapshot dirs named after the VM
    for path in "/var/lib/libvirt/qemu/nvram/${name}_VARS.fd"; do
        [ -f "$path" ] && confirm "   delete NVRAM $path?" && sudo rm -f "$path" && c_ok "   deleted $path"
    done

    c_ok "── $name removed. Freed: $(human "$freed")"
}

# ── modes ─────────────────────────────────────────────────────────────────────
have_virsh=0
command -v virsh >/dev/null 2>&1 && have_virsh=1

case "${1:-}" in
    -h|--help)
        awk 'NR>1 && /^#/{sub(/^# ?/,""); print; next} NR>1 && !/^#/{exit}' "$0"
        exit 0
        ;;
esac

if [ "$have_virsh" -eq 0 ]; then
    c_warn "virsh not found (pacman -S libvirt virt-manager) — only orphan-scan/purge available."
fi

case "${1:-interactive}" in

    interactive)
        [ "$have_virsh" -eq 1 ] || { c_err "virsh required for interactive mode"; exit 1; }
        mapfile -t vms < <(virsh list --all --name | sed '/^$/d')
        if [ "${#vms[@]}" -eq 0 ]; then
            c_info "No VMs defined."
        else
            c_info "Available VMs:"
            i=1
            for vm in "${vms[@]}"; do
                state="$(virsh domstate "$vm" 2>/dev/null || echo '?')"
                printf '  [%d] %-30s (%s)\n' "$i" "$vm" "$state"
                i=$((i+1))
            done
            echo "  [0] cancel"
            read -r -p "Delete which VM? " choice
            case "$choice" in
                0|"") exit 0 ;;
                *)
                    vm="${vms[$((choice-1))]}"
                    [ -n "${vm:-}" ] || { c_err "invalid choice"; exit 1; }
                    confirm "Permanently DELETE '$vm' (destroy + undefine + wipe disks)?" || exit 0
                    confirm "LAST CHANCE — really delete '$vm'?" || exit 0
                    delete_vm "$vm"
                    ;;
            esac
        fi
        # always offer orphan scan after
        read -r -p "Also scan for orphaned disk images? [y/N] " o
        [[ "$o" =~ ^[Yy] ]] && exec "$0" --orphans
        ;;

    --all)
        [ "$have_virsh" -eq 1 ] || { c_err "virsh required"; exit 1; }
        mapfile -t vms < <(virsh list --all --name | sed '/^$/d')
        [ "${#vms[@]}" -gt 0 ] || { c_info "No VMs defined."; exit 0; }
        c_warn "This will delete ALL ${#vms[@]} VMs:"
        printf '  - %s\n' "${vms[@]}"
        confirm "Type yes to nuke ALL of them:" || exit 0
        read -r -p "Are you ABSOLUTELY sure? (type 'DELETE') " sure
        [ "$sure" = "DELETE" ] || { c_warn "aborted."; exit 0; }
        for vm in "${vms[@]}"; do delete_vm "$vm"; done
        ;;

    --orphans)
        found=0
        referenced="$(virsh list --all --name 2>/dev/null | sed '/^$/d' | while read -r vm; do
            virsh dumpxml --inactive "$vm" 2>/dev/null
        done)"
        for dir in "${DISK_DIRS[@]}"; do
            [ -d "$dir" ] || continue
            while IFS= read -r -d '' img; do
                base="$(basename "$img")"
                if ! grep -qF "$base" <<<"$referenced"; then
                    found=1
                    size="$(stat -c%s "$img")"
                    c_warn "orphan: $img ($(human "$size"))"
                    confirm "  delete this orphaned image?" && rm -f "$img" && c_ok "  deleted."
                fi
            done < <(find "$dir" -maxdepth 3 -type f \( -name '*.qcow2' -o -name '*.img' -o -name '*.vdi' -o -name '*.vmdk' -o -name '*.raw' \) -print0 2>/dev/null)
        done
        [ "$found" -eq 0 ] && c_ok "No orphaned images found."
        ;;

    --purge)
        c_warn "This wipes libvirt system storage: images, nvram, save, swaps"
        for d in /var/lib/libvirt/images /var/lib/libvirt/qemu/nvram /var/lib/libvirt/save /var/lib/libvirt/swaps; do
            [ -d "$d" ] || continue
            size="$(du -sb "$d" 2>/dev/null | cut -f1)"
            [ "${size:-0}" -gt 0 ] || continue
            confirm "wipe $d ($(human "$size"))?" && sudo find "$d" -mindepth 1 -delete && c_ok "  wiped $d"
        done
        ;;

    *)
        c_err "unknown option: $1 (see --help)"
        exit 1
        ;;
esac

echo
c_ok "Done. Free space on /: $(df -h / | awk 'NR==2{print $4}')"
