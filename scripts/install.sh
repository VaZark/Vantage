#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Symlink the Vantage effect and script into the user's KWin dirs.
# Usage: scripts/install.sh [--uninstall | --install-plasmoid | ...]
#   --apply-dock [opts]  run scripts/apply-dock.sh (dock options -> Plasma panel; see README)
#   --install-tweaks  add the Vantage Tweaks launcher to the application menu
#   --install-plasmoid  link the Vantage Launcher applet (add it to a panel yourself)
#   --enable         also switch the effect and the script on in kwinrc and reload KWin's scripts
#   --uninstall      remove links
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
effects_dir="$data_dir/kwin/effects"
scripts_dir="$data_dir/kwin/scripts"
plasmoid_link="$data_dir/plasma/plasmoids/io.github.vazark.vantage.launcher"
power_link="$data_dir/plasma/plasmoids/io.github.vazark.vantage.power"

link() { # src dest
    mkdir -p "$(dirname "$2")"
    ln -sfn "$1" "$2"
    echo "linked $2 -> $1"
}

enable=0
case "${1:-}" in
    --uninstall)
        rm -f "$effects_dir/vantage" "$scripts_dir/vantage-script" "$plasmoid_link" "$power_link" "$data_dir/applications/vantage-tweaks.desktop"
        echo "removed links"
        exit 0
        ;;
    --install-plasmoid)
        link "$root/plasmoid/vantage-launcher" "$plasmoid_link"
        link "$root/plasmoid/vantage-power" "$power_link"
        echo "Add 'Vantage Launcher' (it also takes over Super and Alt+F1 from Kickoff) and 'Vantage Power' to a panel via Edit Mode > Add Widgets."
        exit 0
        ;;
    --apply-dock)
        shift
        exec "$root/scripts/apply-dock.sh" "$@"
        ;;
    --install-tweaks)
        mkdir -p "$data_dir/applications"
        sed "s|@ROOT@|$root|" "$root/tweaks/vantage-tweaks.desktop" >"$data_dir/applications/vantage-tweaks.desktop"
        echo "installed $data_dir/applications/vantage-tweaks.desktop"
        exit 0
        ;;
    --enable) enable=1 ;;
    "") ;;
    *)
        echo "unknown option: $1" >&2
        exit 2
        ;;
esac

link "$root/effect" "$effects_dir/vantage"
if [[ -f "$root/script/metadata.json" ]]; then
    link "$root/script" "$scripts_dir/vantage-script"
fi

if [[ "$enable" == 1 ]]; then
    rc="${VANTAGE_KWINRC:-kwinrc}" # test hook: another kwinrc file, KWin is then left alone
    kwriteconfig6 --file "$rc" --group Plugins --key vantageEnabled true
    kwriteconfig6 --file "$rc" --group Plugins --key vantage-scriptEnabled true
    if [[ -z "${VANTAGE_KWINRC:-}" ]]; then
        qdbus6 org.kde.KWin /KWin reconfigure || true
        qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage || true
    fi
    echo "enabled the effect and the script (dynamic workspaces, empty-workspace overview)"
    exit 0
fi
echo "Enable with: scripts/install.sh --enable   (effect and script; the script runs dynamic workspaces)"
echo "By hand:     kwriteconfig6 --file kwinrc --group Plugins --key vantageEnabled true"
echo "             kwriteconfig6 --file kwinrc --group Plugins --key vantage-scriptEnabled true"
echo "Then:        qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage"
echo "Super key:   scripts/install.sh --install-plasmoid; Vantage Launcher on a panel receives Super"
