#!/usr/bin/env bash
# Map the Gnomify dock options onto the native Plasma panel (no dock of our own).
# Usage: scripts/apply-dock.sh [--inspect | --dry-run] [--panel ID] [--floating | --no-floating]
#   --inspect        read-only: print panels, widgets and the keys this script cares about
#   --dry-run        print the planned changes and the JavaScript, change nothing
#   --panel ID       panel to change (default: the panel holding the Icons-only Task Manager)
#   --floating / --no-floating   set panel floating (default: leave as is; no config key for it)
# Keys read from [Effect-gnomify] in kwinrc: DockEdge, DockSize, MenuButton, ShowFavorites.
# Test hook: GNOMIFY_KWINRC=<file> reads the keys from another file.
set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/gnomify"
kwinrc="${GNOMIFY_KWINRC:-kwinrc}"

mode=apply
panel_id=""
floating=""

while (($#)); do
    case "$1" in
        --inspect) mode=inspect ;;
        --dry-run) mode=dry-run ;;
        --panel) panel_id="${2:?--panel needs an id}"; shift ;;
        --floating) floating=true ;;
        --no-floating) floating=false ;;
        -h | --help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

cfg() { # key default
    kreadconfig6 --file "$kwinrc" --group Effect-gnomify --key "$1" --default "$2"
}

edge="$(cfg DockEdge Bottom)"
size="$(cfg DockSize 48)"
menu="$(cfg MenuButton true)"
favs="$(cfg ShowFavorites true)"

case "$edge" in
    Top) location=top ;;
    Bottom) location=bottom ;;
    Left) location=left ;;
    Right) location=right ;;
    *) echo "invalid DockEdge: $edge" >&2; exit 1 ;;
esac
[[ "$size" =~ ^[0-9]+$ ]] && ((size >= 16)) || { echo "invalid DockSize: $size" >&2; exit 1; }
for v in "$menu" "$favs"; do
    [[ "$v" == true || "$v" == false ]] || { echo "invalid boolean: $v" >&2; exit 1; }
done
# Panel thickness: icon size plus 4 px padding on each side.
thickness=$((size + 8))

psd() { qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }

# Read-only: lists every panel and widget, plus launchers of the task manager.
inspect_js() {
    cat <<'EOF'
var out = [];
var ps = panels();
for (var i = 0; i < ps.length; i++) {
    var p = ps[i];
    out.push("panel " + p.id + " location=" + p.location + " thickness=" + p.height +
             " floating=" + p.floating + " hiding=" + p.hiding + " screen=" + p.screen);
    var ws = p.widgets();
    for (var j = 0; j < ws.length; j++) {
        var w = ws[j];
        out.push("  widget " + w.id + " " + w.type);
        if (w.type == "org.kde.plasma.icontasks") {
            w.currentConfigGroup = ["General"];
            out.push("    launchers=" + w.readConfig("launchers", ""));
        }
    }
}
print(out.join("\n"));
EOF
}

plan() {
    echo "DockEdge=$edge -> panel location $location"
    echo "DockSize=$size -> panel thickness $thickness"
    echo "MenuButton=$menu, ShowFavorites=$favs, floating=${floating:-unchanged}"
}

case "$mode" in
    inspect)
        psd "$(inspect_js)"
        ;;
    dry-run)
        plan
        echo "--- current panels (read-only) ---"
        psd "$(inspect_js)" || echo "plasmashell not reachable"
        ;;
esac
