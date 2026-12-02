#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Create (or remove) the Vantage panel: a slim native Plasma panel (on any edge, Top by default) with
# the workspace dots on the left, the digital clock (with its calendar popup) centred like
# GNOME's, and the system tray on the right. Nothing here is custom: every widget is
# the stock Plasma one, so clicks, popups and global shortcuts work as in any Plasma panel.
# Usage: scripts/apply-panel.sh [--create | --remove | --dry-run] [--backup]
#   --create    create the panel, or rebuild it when one is already tracked
#   --remove    delete the panel created by this script
#   --dry-run   print the plan and the JavaScript, change nothing
#   --backup    copy ~/.config/plasma-org.kde.plasma.desktop-appletsrc to the state dir first
# Keys read from [Effect-vantage] in kwinrc: PanelHeight (28), PanelOpacity (Translucent),
# PanelEdge (Auto or Top: along the top; Bottom, Left, Right: along that side).
set -euo pipefail

applets_rc="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/vantage"
id_file="$state_dir/panel-id"
# Renamed from topbar-panel-id when the top bar became "the panel".
[[ -f "$id_file" || ! -f "$state_dir/topbar-panel-id" ]] || mv "$state_dir/topbar-panel-id" "$id_file"
indicator="io.github.vazark.vantage.launcher"

action=create dry=false backup=false
while (($#)); do
    case "$1" in
        --create) action=create ;;
        --remove) action=remove ;;
        --dry-run) dry=true ;;
        --backup) backup=true ;;
        -h | --help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

cfg() { kreadconfig6 --file kwinrc --group Effect-vantage --key "$1" --default "$2"; }
height="$(cfg PanelHeight 28)"
if ! [[ "$height" =~ ^[0-9]+$ ]] || ((height < 16 || height > 64)); then echo "invalid PanelHeight: $height" >&2; exit 1; fi
case "$(cfg PanelOpacity Translucent)" in
    Adaptive) opacity=adaptive ;;
    Opaque) opacity=opaque ;;
    Translucent) opacity=translucent ;;
    *) echo "invalid PanelOpacity" >&2; exit 1 ;;
esac
case "$(cfg PanelEdge Auto)" in
    Auto | Top) edge=top ;;
    Bottom) edge=bottom ;;
    Left) edge=left ;;
    Right) edge=right ;;
    *) echo "invalid PanelEdge" >&2; exit 1 ;;
esac
tracked=""
[[ ! -f "$id_file" ]] || tracked="$(tr -dc '0-9' <"$id_file")"

psd() { qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }

create_js() {
    cat <<EOF
var tracked = "$tracked";
var bar = null, ps = panels();
for (var i = 0; i < ps.length; i++) if (tracked !== "" && String(ps[i].id) === tracked) bar = ps[i];
if (!bar) bar = new Panel;
bar.location = "$edge";
bar.height = $height;
bar.floating = false;
bar.hiding = "none";
bar.lengthMode = "fill";
bar.opacity = "$opacity";
var old = bar.widgets();
for (var j = 0; j < old.length; j++) old[j].remove();
bar.addWidget("$indicator");
var left = bar.addWidget("org.kde.plasma.panelspacer");
left.currentConfigGroup = ["General"]; left.writeConfig("expanding", "true");
bar.addWidget("org.kde.plasma.digitalclock");
var right = bar.addWidget("org.kde.plasma.panelspacer");
right.currentConfigGroup = ["General"]; right.writeConfig("expanding", "true");
bar.addWidget("org.kde.plasma.systemtray");
print("PANEL " + bar.id);
EOF
}

remove_js() {
    cat <<EOF
var ps = panels();
for (var i = 0; i < ps.length; i++) if (String(ps[i].id) === "$tracked") ps[i].remove();
print("removed panel $tracked");
EOF
}

if [[ "$action" == remove ]]; then
    [[ -n "$tracked" ]] || { echo "no panel tracked in $id_file" >&2; exit 1; }
    js="$(remove_js)"
else
    js="$(create_js)"
fi

if [[ "$dry" == true ]]; then
    echo "$action panel: height $height, opacity $opacity, tracked id: ${tracked:-none}"
    echo "--- JavaScript that would run ---"
    echo "$js"
    exit 0
fi

mkdir -p "$state_dir"
if [[ "$backup" == true && -f "$applets_rc" ]]; then
    dest="$state_dir/plasma-org.kde.plasma.desktop-appletsrc.$(date +%Y%m%d-%H%M%S)"
    cp -p "$applets_rc" "$dest"
    echo "backed up panel config to $dest"
fi
out="$(psd "$js")"
echo "$out"
if [[ "$action" == create ]]; then
    [[ "$out" == "PANEL "* ]] || { echo "panel creation failed" >&2; exit 1; }
    printf '%s\n' "${out#PANEL }" >"$id_file"
else
    rm -f "$id_file"
fi
