#!/usr/bin/env bash
# Symlink the Gnomify effect (and script, once present) into the user's KWin dirs.
# Usage: scripts/install.sh [--uninstall]
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
effects_dir="${XDG_DATA_HOME:-$HOME/.local/share}/kwin/effects"
scripts_dir="${XDG_DATA_HOME:-$HOME/.local/share}/kwin/scripts"

link() { # src dest
    mkdir -p "$(dirname "$2")"
    ln -sfn "$1" "$2"
    echo "linked $2 -> $1"
}

if [[ "${1:-}" == "--uninstall" ]]; then
    rm -f "$effects_dir/gnomify" "$scripts_dir/gnomify-script"
    echo "removed links"
    exit 0
fi

link "$root/effect" "$effects_dir/gnomify"
if [[ -f "$root/script/metadata.json" ]]; then
    link "$root/script" "$scripts_dir/gnomify-script"
fi

echo "Enable with: kwriteconfig6 --file kwinrc --group Plugins --key gnomifyEnabled true"
echo "Then:        qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect gnomify"
