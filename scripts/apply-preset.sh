#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Apply a preset (presets/<name>.conf) to the Vantage effect settings in kwinrc.
# Usage: scripts/apply-preset.sh <name> [--group Effect-vantage] [--dry-run]
#        scripts/apply-preset.sh --list
# Writes only the keys the preset names; every other setting is left alone. The previous
# values of those keys are saved to ~/.local/state/vantage/preset-backup-<time>.conf, which is a
# preset itself, so `apply-preset.sh --file <that file>` undoes the change.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/vantage"
group="Effect-vantage"
rc="${VANTAGE_KWINRC:-kwinrc}"   # test hook: another kwinrc file
dry=false
file=""
name=""

while (($#)); do
    case "$1" in
        --list) find "$root/presets" -name '*.conf' -printf '%f\n' | sed 's/\.conf$//' | sort; exit 0 ;;
        --group) group="${2:?--group needs a name}"; shift ;;
        --dry-run) dry=true ;;
        --file) file="${2:?--file needs a path}"; shift ;;
        -h | --help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        -*) echo "unknown option: $1" >&2; exit 2 ;;
        *) name="$1" ;;
    esac
    shift
done

[[ -n "$file" ]] || { [[ -n "$name" ]] || { echo "preset name needed (see --list)" >&2; exit 2; }; file="$root/presets/$name.conf"; }
[[ -f "$file" ]] || { echo "no such preset: $file" >&2; exit 1; }

keys=()
while IFS='=' read -r key value; do
    [[ -z "$key" || "$key" == \#* ]] && continue
    keys+=("$key=$value")
done <"$file"

if [[ "$dry" == true ]]; then
    printf 'would write to [%s]:\n' "$group"
    printf '  %s\n' "${keys[@]}"
    exit 0
fi

mkdir -p "$state_dir"
backup="$state_dir/preset-backup-$(date +%Y%m%d-%H%M%S).conf"
: >"$backup"
for kv in "${keys[@]}"; do
    key="${kv%%=*}"
    echo "$key=$(kreadconfig6 --file "$rc" --group "$group" --key "$key")" >>"$backup"
done
for kv in "${keys[@]}"; do
    if [[ -z "${kv#*=}" ]]; then   # an empty value (key was unset before) removes the key again
        kwriteconfig6 --file "$rc" --group "$group" --key "${kv%%=*}" --delete
    else
        kwriteconfig6 --file "$rc" --group "$group" --key "${kv%%=*}" -- "${kv#*=}"
    fi
done
echo "applied $(basename "$file") to [$group]; previous values in $backup"
# Backups and exports made before a setting was retired still name it.
if [[ "$group" == Effect-vantage ]]; then
    VANTAGE_KWINRC="$rc" python3 "$root/settings/vantage_config.py" migrate-layout
fi
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect "${group#Effect-}" >/dev/null 2>&1 || true
