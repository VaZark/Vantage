#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Fresh install: symlink the Vantage effect, script and Launcher applet into the user's KWin and Plasma dirs.
# Coming from an older version: scripts/upgrade.sh.
# Usage: scripts/install.sh [--enable | --uninstall | --apply-dock [opts]]
#   --apply-dock [opts]  run scripts/apply-dock.sh (dock options -> Plasma panel; see docs/reference.md)
#   --enable         also switch the effect and the script on in kwinrc and reload KWin's scripts
#   --uninstall      remove links, those of retired parts included
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
effects_dir="$data_dir/kwin/effects"
scripts_dir="$data_dir/kwin/scripts"
plasmoid_link="$data_dir/plasma/plasmoids/io.github.vazark.vantage.launcher"

link() { # src dest
    mkdir -p "$(dirname "$2")"
    ln -sfn "$1" "$2"
    echo "linked $2 -> $1"
}

enable=0
case "${1:-}" in
    --uninstall)
        rm -f "$effects_dir/vantage" "$scripts_dir/vantage-script" "$plasmoid_link" "$data_dir/applications/vantage-tweaks.desktop"
        for old in "$data_dir"/plasma/plasmoids/io.github.vazark.vantage.{workspaceindicator,power}; do
            if [[ -L "$old" ]]; then rm "$old"; fi
        done
        echo "removed links"
        exit 0
        ;;
    --apply-dock)
        shift
        exec "$root/scripts/apply-dock.sh" "$@"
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
link "$root/plasmoid/vantage-launcher" "$plasmoid_link"

if [[ "$enable" == 1 ]]; then
    rc="${VANTAGE_KWINRC:-kwinrc}" # test hook: another kwinrc file, KWin is then left alone
    kwriteconfig6 --file "$rc" --group Plugins --key vantageEnabled true
    kwriteconfig6 --file "$rc" --group Plugins --key vantage-scriptEnabled true
    if [[ -z "${VANTAGE_KWINRC:-}" ]]; then
        qdbus6 org.kde.KWin /KWin reconfigure || true
        qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage || true
    fi
    echo "enabled the effect and the script (dynamic workspaces, empty-workspace overview)"
fi
echo "Add 'Vantage Launcher' (it also takes over Super and Alt+F1 from Kickoff) to a panel via Edit Mode > Add Widgets. For a power menu, add KDE's own 'Leave' widget (org.kde.plasma.lock_logout) the same way."
[[ "$enable" == 1 ]] && exit 0
echo "Enable with: scripts/install.sh --enable   (effect and script; the script runs dynamic workspaces)"
echo "By hand:     kwriteconfig6 --file kwinrc --group Plugins --key vantageEnabled true"
echo "             kwriteconfig6 --file kwinrc --group Plugins --key vantage-scriptEnabled true"
echo "Then:        qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage"
echo "Upgrading:   scripts/upgrade.sh moves settings saved by an older version"
