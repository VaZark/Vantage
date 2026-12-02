#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Bring an existing install up to this checkout: move settings saved under retired names, drop links
# to retired parts and refresh the others. Safe to run twice. A first install is scripts/install.sh.
# Usage: scripts/upgrade.sh
set -euo pipefail

if [[ $# -gt 0 ]]; then
    echo "unknown option: $1" >&2
    exit 2
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
plasmoids="$data_dir/plasma/plasmoids"
rc="${VANTAGE_KWINRC:-kwinrc}"
# Noted first: after the checkout moved, the launcher's link dangles too and would be dropped below.
launcher=false
if [[ -L "$plasmoids/io.github.vazark.vantage.launcher" ]]; then launcher=true; fi

# The top bar became "the panel" (decision 0038).
for pair in TopBarEdge:PanelEdge TopBarHeight:PanelHeight TopBarOpacity:PanelOpacity; do
    old="${pair%%:*}" new="${pair##*:}"
    value="$(kreadconfig6 --file "$rc" --group Effect-vantage --key "$old")"
    [[ -n "$value" ]] || continue
    kwriteconfig6 --file "$rc" --group Effect-vantage --key "$new" "$value"
    kwriteconfig6 --file "$rc" --group Effect-vantage --key "$old" --delete
    echo "migrated $old=$value to $new"
done
if [[ "$(kreadconfig6 --file "$rc" --group Effect-vantage --key PanelInOverview)" == TopBar ]]; then
    kwriteconfig6 --file "$rc" --group Effect-vantage --key PanelInOverview Panel
    echo "migrated PanelInOverview=TopBar to Panel"
fi
# Layout and edge settings became ordered stacks (decision 0041).
VANTAGE_KWINRC="$rc" python3 "$root/settings/vantage_config.py" migrate-layout

for link in "$plasmoids"/io.github.vazark.vantage.*; do
    if [[ -L "$link" && ! -e "$link" ]]; then
        rm "$link"
        echo "removed dangling link $link"
    fi
done

"$root/scripts/install.sh" >/dev/null
if [[ "$launcher" == true ]]; then
    "$root/scripts/install.sh" --install-plasmoid >/dev/null
fi
echo "upgraded; log out and in so KWin and Plasma load the new version"
