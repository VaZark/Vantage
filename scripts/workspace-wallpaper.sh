#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Per-workspace wallpapers for Vantage: edit the kwinrc keys and, optionally, apply them to the real desktop.
# Usage: scripts/workspace-wallpaper.sh <command>
#   --list               show each workspace's wallpaper entry, the sync flag and the saved original
#   --set N PATH         workspace N (1-based) shows PATH (absolute path or URL); "" clears it
#   --sync on|off        WorkspaceWallpaperSync: the KWin script applies the wallpaper on every switch
#                        (turning it on saves the original first; turning it off restores it)
#   --apply-current      set the real desktop wallpaper to the current workspace's entry now
#   --restore            put the saved original Plasma wallpaper back and turn Sync off
#   --save-original      save the current Plasma wallpaper if nothing is saved yet (done by --sync on and --apply-current)
# Keys: WorkspaceWallpapers and WorkspaceWallpaperSync in [Effect-vantage] of kwinrc, mirrored in
# [Script-vantage-script] because a KWin script can only read its own group (docs/decisions/0003, 0010).
# The original wallpaper ("<plugin>|<image>") is kept in ~/.local/state/vantage/workspace-wallpaper.original
# and in the script group as WorkspaceWallpaperOriginal. Writes to the desktop go through
# plasmashell's evaluateScript; nothing is written to the desktop except by --apply-current,
# --sync on/off and --restore.
# Test hooks: VANTAGE_KWINRC=<file> uses another kwinrc; VANTAGE_NO_PLASMA=1 never calls plasmashell.
set -euo pipefail

kwinrc="${VANTAGE_KWINRC:-kwinrc}"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/vantage"
original_file="$state_dir/workspace-wallpaper.original"
effect_group=Effect-vantage
script_group=Script-vantage-script

die() { echo "workspace-wallpaper: $*" >&2; exit 1; }

kread() { # group key default
    kreadconfig6 --file "$kwinrc" --group "$1" --key "$2" --default "$3"
}
kwrite() { # group key value
    kwriteconfig6 --file "$kwinrc" --group "$1" --key "$2" "$3"
}
reconfigure() {
    [[ -n "${VANTAGE_NO_PLASMA:-}" ]] || qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
}

workspace_count() {
    qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count 2>/dev/null || echo 1
}
current_workspace() {
    qdbus6 org.kde.KWin /KWin org.kde.KWin.currentDesktop 2>/dev/null || echo 1
}

# Print the entries of WorkspaceWallpapers one per line, empty entries kept.
read_entries() {
    local raw
    raw="$(kread "$effect_group" WorkspaceWallpapers "")"
    [[ -z "$raw" ]] && return 0
    # A trailing separator would be dropped by read, so add a sentinel and strip it.
    local IFS=,
    local -a parts
    read -r -a parts <<<"$raw,x"
    unset 'parts[${#parts[@]}-1]'
    printf '%s\n' "${parts[@]}"
}

# Run Plasma scripting JS in plasmashell and print what it print()s.
plasma() {
    [[ -z "${VANTAGE_NO_PLASMA:-}" ]] || die "plasmashell calls are disabled (VANTAGE_NO_PLASMA)"
    qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"
}

# "<plugin>|<image>" of the first desktop containment as it is right now.
current_wallpaper() {
    plasma 'const d = desktops()[0];
        const plugin = d.wallpaperPlugin;
        d.currentConfigGroup = ["Wallpaper", plugin, "General"];
        print(plugin + "|" + d.readConfig("Image"));'
}

save_original() {
    if [[ -s "$original_file" ]]; then
        return 0
    fi
    local now
    now="$(current_wallpaper)"
    [[ "$now" == *"|"* && "${now%%|*}" != "" ]] || die "could not read the current wallpaper from plasmashell: '$now'"
    mkdir -p "$state_dir"
    printf '%s\n' "$now" >"$original_file"
    kwrite "$script_group" WorkspaceWallpaperOriginal "$now"
    echo "saved original wallpaper: $now"
}

original() {
    [[ -s "$original_file" ]] || return 1
    head -n 1 "$original_file"
}

# Apply "<plugin>|<image>" to every desktop containment; does nothing if already set.
apply() {
    local wanted="$1" plugin image
    plugin="${wanted%%|*}"
    image="${wanted#*|}"
    # JSON-style quoting is enough for the paths this script accepts (no quotes, backslashes or newlines).
    plasma "const plugin = \"$plugin\"; const image = \"$image\";
        desktops().forEach(function (d) {
            const group = [\"Wallpaper\", plugin, \"General\"];
            d.currentConfigGroup = group;
            const same = d.wallpaperPlugin === plugin
                && (plugin !== \"org.kde.image\" || d.readConfig(\"Image\") === image);
            if (same) { return; }
            d.wallpaperPlugin = plugin;
            d.currentConfigGroup = group;
            if (image !== \"\") { d.writeConfig(\"Image\", image); d.reloadConfig(); }
        });" >/dev/null
}

normalise() { # absolute path -> file URL, URL kept
    local value="$1"
    [[ "$value" =~ [\"\\,] ]] && die "paths may not contain quotes, backslashes or commas: $value"
    if [[ "$value" == /* ]]; then
        [[ -f "$value" ]] || die "no such file: $value"
        printf 'file://%s\n' "$value"
    else
        printf '%s\n' "$value"
    fi
}

entry_for() { # 1-based workspace number -> entry (maybe empty)
    local n="$1" i=0 line
    while IFS= read -r line; do
        i=$((i + 1))
        if ((i == n)); then
            printf '%s\n' "$line"
            return 0
        fi
    done < <(read_entries)
    printf '\n'
}

cmd_list() {
    local count sync current i entry
    count="$(workspace_count)"
    current="$(current_workspace)"
    sync="$(kread "$effect_group" WorkspaceWallpaperSync false)"
    for ((i = 1; i <= count; i++)); do
        entry="$(entry_for "$i")"
        printf '%s %d: %s\n' "$([[ "$i" == "$current" ]] && echo '*' || echo ' ')" "$i" "${entry:-(Plasma wallpaper)}"
    done
    echo "WorkspaceWallpaperSync: $sync"
    echo "saved original: $(original || echo '(none)')"
}

cmd_set() {
    local n="${1:-}" value="${2-}"
    [[ "$n" =~ ^[1-9][0-9]*$ ]] || die "--set needs a workspace number (1-based) and a path"
    [[ $# -ge 2 ]] || die "--set N PATH (use \"\" to clear)"
    [[ -z "$value" ]] || value="$(normalise "$value")"
    local -a entries=()
    local line i
    while IFS= read -r line; do entries+=("$line"); done < <(read_entries)
    for ((i = ${#entries[@]}; i < n; i++)); do entries+=(""); done
    entries[n - 1]="$value"
    # Drop trailing empty entries; the effect treats missing entries as empty.
    while ((${#entries[@]} > 0)) && [[ -z "${entries[${#entries[@]} - 1]}" ]]; do
        unset 'entries[${#entries[@]}-1]'
    done
    local joined="" first=true
    for line in "${entries[@]}"; do
        $first || joined+=","
        joined+="$line"
        first=false
    done
    kwrite "$effect_group" WorkspaceWallpapers "$joined"
    kwrite "$script_group" WorkspaceWallpapers "$joined"
    reconfigure
    echo "workspace $n: ${value:-(Plasma wallpaper)}"
}

set_sync() { # true|false
    kwrite "$effect_group" WorkspaceWallpaperSync "$1"
    kwrite "$script_group" WorkspaceWallpaperSync "$1"
    reconfigure
}

cmd_apply_current() {
    save_original
    local entry wanted
    entry="$(entry_for "$(current_workspace)")"
    if [[ -n "$entry" ]]; then
        wanted="org.kde.image|$entry"
    else
        wanted="$(original)"
    fi
    apply "$wanted"
    echo "applied: ${wanted#*|}"
}

cmd_restore() {
    set_sync false
    local saved
    saved="$(original)" || die "no saved original in $original_file"
    apply "$saved"
    echo "restored: $saved (Sync is off)"
}

cmd_sync() {
    case "${1:-}" in
        on)
            save_original
            kwrite "$script_group" WorkspaceWallpaperOriginal "$(original)"
            set_sync true
            echo "sync on"
            ;;
        off)
            if original >/dev/null; then cmd_restore; else set_sync false; echo "sync off"; fi
            ;;
        *) die "--sync on|off" ;;
    esac
}

(($#)) || { sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
case "$1" in
    --list) cmd_list ;;
    --set) shift; cmd_set "$@" ;;
    --sync) shift; cmd_sync "$@" ;;
    --apply-current) cmd_apply_current ;;
    --restore) cmd_restore ;;
    --save-original) save_original ;;
    -h | --help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//' ;;
    *) die "unknown option: $1" ;;
esac
