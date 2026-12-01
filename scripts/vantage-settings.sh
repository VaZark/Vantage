#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Export or import every Vantage setting: backup, or move to another machine.
# Usage: scripts/vantage-settings.sh export [FILE]    (default: vantage-settings-<date>.tar.gz)
#        scripts/vantage-settings.sh import FILE [--dry-run]
#        scripts/vantage-settings.sh reset [PRESET]   (all settings to defaults, then optionally a preset;
#                                                      the current values are saved first to ~/.local/state/vantage/)
# The archive holds: effect.conf (all effect settings, a preset file), script.conf (the KWin
# script's group), app-folders.json (the application grid's folders and order, if present).
# Not included: Plasma's favourites (they live in KDE's activity store; the dock reads them
# from there) and panel layouts (use apply-dock.sh --backup). Import keeps the previous values
# in ~/.local/state/vantage/ (apply-preset.sh backup) and renames an existing folders file to
# app-folders.json.bak-<time>.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
rc="${VANTAGE_KWINRC:-kwinrc}"
cfg_dir="${XDG_CONFIG_HOME:-$HOME/.config}/vantage"
folders="$cfg_dir/app-folders.json"
script_group="Script-vantage-script"

die() { echo "$*" >&2; exit 1; }

# Every key=value of a kwinrc group, as a preset file.
dump_group() { # group
    local path
    [[ "$rc" == */* ]] && path="$rc" || path="${XDG_CONFIG_HOME:-$HOME/.config}/$rc"
    [[ -f "$path" ]] || return 0
    awk -v g="[$1]" '/^\[/ { on = ($0 == g); next } on && /^[A-Za-z0-9_]+=/ { print }' "$path"
}

case "${1:-}" in
    export)
        out="${2:-vantage-settings-$(date +%Y%m%d).tar.gz}"
        tmp="$(mktemp -d)"
        trap 'rm -rf "$tmp"' EXIT
        python3 "$root/scripts/dump-config.py" --current >"$tmp/effect.conf"
        dump_group "$script_group" >"$tmp/script.conf"
        files=(effect.conf script.conf)
        if [[ -f "$folders" ]]; then
            cp "$folders" "$tmp/app-folders.json"
            files+=(app-folders.json)
        fi
        tar -C "$tmp" -czf "$out" "${files[@]}"
        echo "wrote $out (${files[*]})"
        ;;
    import)
        file="${2:?import needs a file}"
        dry=()
        [[ "${3:-}" == --dry-run ]] && dry=(--dry-run)
        [[ -f "$file" ]] || die "no such file: $file"
        tmp="$(mktemp -d)"
        trap 'rm -rf "$tmp"' EXIT
        tar -C "$tmp" -xzf "$file" --no-same-owner
        [[ -f "$tmp/effect.conf" ]] || die "not a Vantage settings archive: effect.conf missing"
        "$root/scripts/apply-preset.sh" --file "$tmp/effect.conf" "${dry[@]}"
        if [[ -s "$tmp/script.conf" ]]; then
            "$root/scripts/apply-preset.sh" --file "$tmp/script.conf" --group "$script_group" "${dry[@]}"
        fi
        if [[ -f "$tmp/app-folders.json" ]]; then
            if ((${#dry[@]})); then
                echo "would restore $folders"
            else
                mkdir -p "$cfg_dir"
                [[ ! -f "$folders" ]] || mv "$folders" "$folders.bak-$(date +%Y%m%d-%H%M%S)"
                cp "$tmp/app-folders.json" "$folders"
            fi
        fi
        echo "imported. Reload the effect: qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect vantage; ...loadEffect vantage"
        ;;
    reset)
        python3 "$root/settings/vantage_config.py" reset-all ${2:+"$2"}
        echo "reset to defaults${2:+, then preset $2}. Undo: scripts/apply-preset.sh --file ~/.local/state/vantage/reset-backup-<time>.conf"
        ;;
    *) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
