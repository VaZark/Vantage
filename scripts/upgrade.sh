#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Bring an existing install up to this checkout: move settings saved under retired names, delete the
# ones nothing reads any more, drop links and files of retired parts and refresh the others. Safe to
# run twice. A first install is scripts/install.sh.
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

# The top bar became "the panel" (decision 0038).
for pair in TopBarEdge:PanelEdge TopBarHeight:PanelHeight TopBarOpacity:PanelOpacity; do
    old="${pair%%:*}" new="${pair##*:}"
    value="$(kreadconfig6 --file "$rc" --group Effect-vantage --key "$old")"
    [[ -n "$value" ]] || continue
    # A value already saved under the new name is the later choice.
    if [[ -z "$(kreadconfig6 --file "$rc" --group Effect-vantage --key "$new")" ]]; then
        kwriteconfig6 --file "$rc" --group Effect-vantage --key "$new" "$value"
        echo "migrated $old=$value to $new"
    fi
    kwriteconfig6 --file "$rc" --group Effect-vantage --key "$old" --delete
done
if [[ "$(kreadconfig6 --file "$rc" --group Effect-vantage --key PanelInOverview)" == TopBar ]]; then
    kwriteconfig6 --file "$rc" --group Effect-vantage --key PanelInOverview Panel
    echo "migrated PanelInOverview=TopBar to Panel"
fi
# Layout and edge settings became ordered stacks (decision 0041).
VANTAGE_KWINRC="$rc" python3 "$root/settings/vantage_config.py" migrate-layout

# Retired and not carried over, though some have newer counterparts: nothing has read them since,
# so migrating now would change the look. The value is printed in case it is wanted back.
for old in DockOpacity DockBorderWidth DockBorderOpacity DockFavorites ShowDock ShowStripWithBoxes \
    OverviewPanelTransparent GridPanelTransparent OverviewUseSuper SuperTapWindowMs \
    GridFolderWidth GridFolderColumns GridFolderDim GridFolderOpacity; do
    value="$(kreadconfig6 --file "$rc" --group Effect-vantage --key "$old")"
    [[ -n "$value" ]] || continue
    kwriteconfig6 --file "$rc" --group Effect-vantage --key "$old" --delete
    echo "removed unused setting $old=$value"
done

for link in "$plasmoids"/io.github.vazark.vantage.*; do
    if [[ -L "$link" && ! -e "$link" ]]; then
        rm "$link"
        echo "removed dangling link $link"
    fi
done
# The launcher entry of the settings app that System Settings replaced (decision 0025).
tweaks="$data_dir/applications/vantage-tweaks.desktop"
if [[ -f "$tweaks" ]]; then
    rm "$tweaks"
    echo "removed $tweaks"
fi

"$root/scripts/install.sh" >/dev/null # relinks effect, script and launcher
echo "upgraded; log out and in so KWin and Plasma load the new version"
