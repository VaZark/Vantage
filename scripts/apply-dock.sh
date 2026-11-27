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

# JS shared by query and apply: picks the dock panel into `p` (null if none).
pick_js() {
    cat <<EOF
var wantId = "$panel_id";
var p = null;
var ps = panels();
for (var i = 0; i < ps.length && !p; i++) {
    if (wantId !== "") {
        if (String(ps[i].id) === wantId) p = ps[i];
        continue;
    }
    var ws0 = ps[i].widgets();
    for (var k = 0; k < ws0.length; k++) {
        if (ws0[k].type == "org.kde.plasma.icontasks") { p = ps[i]; break; }
    }
}
function isLauncher(t) {
    return ["org.kde.plasma.kickoff", "org.kde.plasma.kicker",
            "org.kde.plasma.kickerdash", "org.kde.plasma.simplemenu"].indexOf(t) >= 0;
}
EOF
}

# Read-only: prints "panelId<TAB>launchers<TAB>launcherPlugin" for the dock panel.
query_js() {
    pick_js
    cat <<'EOF'
if (!p) { print("none"); } else {
    var ws = p.widgets(), lau = "", plug = "";
    for (var j = 0; j < ws.length; j++) {
        if (ws[j].type == "org.kde.plasma.icontasks") {
            ws[j].currentConfigGroup = ["General"];
            lau = ws[j].readConfig("launchers", "");
        }
        if (isLauncher(ws[j].type)) plug = ws[j].type;
    }
    print(p.id + "\t" + lau + "\t" + plug);
}
EOF
}

jsq() { # escape for a double-quoted JS string
    local s="${1//\\/\\\\}"
    printf '%s' "${s//\"/\\\"}"
}

# The write script. $1 = launchers to set ("-" leaves them alone),
# $2 = launcher plugin to add when MenuButton=true and none exists.
apply_js() {
    pick_js
    cat <<EOF
var launchers = "$(jsq "$1")";
var addPlugin = "$(jsq "$2")";
if (!p) { print("no dock panel found"); } else {
    p.location = "$location";
    p.height = $thickness;
$([[ -n "$floating" ]] && echo "    p.floating = $floating;")
    var ws = p.widgets(), haveMenu = false;
    for (var j = 0; j < ws.length; j++) {
        var w = ws[j];
        if (isLauncher(w.type)) {
            if ($menu) { haveMenu = true; } else { w.remove(); }
        } else if (w.type == "org.kde.plasma.icontasks" && launchers !== "-") {
            w.currentConfigGroup = ["General"];
            w.writeConfig("launchers", launchers);
            w.reloadConfig();
        }
    }
    if ($menu && !haveMenu && addPlugin !== "") p.addWidget(addPlugin);
    print("panel " + p.id + " -> $location, thickness $thickness");
}
EOF
}

# Launcher state lives next to the backups so MenuButton/ShowFavorites can be undone.
launchers_file="$state_dir/dock-launchers.orig"
menu_file="$state_dir/dock-menu-plugin.orig"
default_menu_plugin="org.kde.plasma.kickoff"

# Decide what to write: prints "<launchers>\n<menu plugin to add>" and saves state.
decide() {
    local row lau plug
    row="$(psd "$(query_js)")"
    [[ "$row" != none ]] || { echo "no dock panel found" >&2; exit 1; }
    IFS=$'\t' read -r _ lau plug <<<"$row"
    [[ "$mode" != apply ]] || mkdir -p "$state_dir"
    if [[ "$favs" == false ]]; then
        # Keep the first non-empty value so re-running never records "" as the original.
        [[ "$mode" != apply || -z "$lau" || -f "$launchers_file" ]] || printf '%s' "$lau" >"$launchers_file"
        want_launchers=""
    elif [[ -f "$launchers_file" && -z "$lau" ]]; then
        want_launchers="$(cat "$launchers_file")"
    else
        want_launchers="-"
    fi
    if [[ "$menu" == false ]]; then
        [[ "$mode" != apply || -z "$plug" || -f "$menu_file" ]] || printf '%s' "$plug" >"$menu_file"
        want_menu=""
    elif [[ -f "$menu_file" ]]; then
        want_menu="$(cat "$menu_file")"
    else
        want_menu="$default_menu_plugin"
    fi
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
        decide
        echo "--- JavaScript that would run ---"
        apply_js "$want_launchers" "$want_menu"
        ;;
    apply)
        decide
        psd "$(apply_js "$want_launchers" "$want_menu")"
        # Once shown again, the saved originals are no longer needed.
        [[ "$favs" == false ]] || rm -f "$launchers_file"
        [[ "$menu" == false ]] || rm -f "$menu_file"
        ;;
esac
