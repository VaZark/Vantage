#!/usr/bin/env bash
# Symlink the Vantage effect and script into the user's KWin dirs.
# Usage: scripts/install.sh [--uninstall | --enable-super | --disable-super]
#   --enable-super   let Vantage own bare Super (opt-in; reversible)
#   --disable-super  give bare Super back to the Plasma launcher
#   --apply-dock [opts]  run scripts/apply-dock.sh (dock options -> Plasma panel; see README)
#   --install-tweaks  add the Vantage Tweaks launcher to the application menu
#   --install-launcher  link the Vantage Launcher applet (replaces Kickoff via Show Alternatives)
#   --install-plasmoid  link the workspace indicator applet (add it to a panel yourself)
#   --uninstall      remove links and give Super back
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
effects_dir="$data_dir/kwin/effects"
scripts_dir="$data_dir/kwin/scripts"
plasmoid_link="$data_dir/plasma/plasmoids/io.github.vazark.vantage.workspaceindicator"
launcher_link="$data_dir/plasma/plasmoids/io.github.vazark.vantage.launcher"

link() { # src dest
    mkdir -p "$(dirname "$2")"
    ln -sfn "$1" "$2"
    echo "linked $2 -> $1"
}

case "${1:-}" in
    --uninstall)
        "$root/scripts/super-takeover.py" restore || true
        rm -f "$effects_dir/vantage" "$scripts_dir/vantage-script" "$plasmoid_link" "$launcher_link" "$data_dir/applications/vantage-tweaks.desktop"
        echo "removed links"
        exit 0
        ;;
    --install-launcher)
        link "$root/plasmoid/vantage-launcher" "$launcher_link"
        echo "Replace your Plasma launcher via Show Alternatives > Vantage Launcher."
        exit 0
        ;;
    --install-plasmoid)
        link "$root/plasmoid/vantage-workspace-indicator" "$plasmoid_link"
        echo "Add 'Vantage Workspace Indicator' to a panel via Edit Mode > Add Widgets."
        exit 0
        ;;
    --enable-super)
        exec "$root/scripts/super-takeover.py" take
        ;;
    --disable-super)
        exec "$root/scripts/super-takeover.py" restore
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

echo "Enable with: kwriteconfig6 --file kwinrc --group Plugins --key vantageEnabled true"
echo "Then:        qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage"
echo "Optional:    scripts/install.sh --enable-super   (Vantage owns bare Super; reversible)"
