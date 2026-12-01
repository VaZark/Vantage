#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Map the Vantage dock options onto the native Plasma panel (no dock of our own).
# Usage: scripts/apply-dock.sh [--inspect | --dry-run] [--panel ID] [--floating | --no-floating]
#   --inspect        read-only: print panels, widgets and the keys this script cares about
#   --dry-run        print the planned changes and the JavaScript, change nothing
#   --panel ID       panel to change (default: the panel holding the Icons-only Task Manager)
#   --backup         copy ~/.config/plasma-org.kde.plasma.desktop-appletsrc to the state dir first
#   --restore        put the newest backup back (restarts plasmashell; with --dry-run only prints)
#   --floating / --no-floating   set panel floating (default: leave as is; no config key for it)
#   --create-dock    create (or update) a second, GNOME-style dock panel; the original panel is untouched
#   --remove-dock    delete the dock created above (its id is kept in the state dir)
#   --menu-position start|end   menu button before or after the tasks (default: start)
#   --autohide [off|autohide|dodge]   dock visibility (default: off; bare flag means dodge)
#   --hide-original  with --create-dock: set the original panel to auto-hide (undone by --remove-dock)
# Keys read from [Effect-vantage] in kwinrc: DockEdge, DockSize, MenuButton, ShowFavorites.
# Test hook: VANTAGE_KWINRC=<file> reads the keys from another file.
set -euo pipefail

applets_rc="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/vantage"
kwinrc="${VANTAGE_KWINRC:-kwinrc}"

mode=apply
panel_id=""
floating=""
backup=false
dry=false
dock_action=""
menu_position=start
autohide=off
hide_original=false

while (($#)); do
    case "$1" in
        --inspect) mode=inspect ;;
        --dry-run) mode="dry-run"; dry=true ;;
        --panel) panel_id="${2:?--panel needs an id}"; shift ;;
        --backup) backup=true ;;
        --restore) restore_requested=true; mode=restore ;;
        --floating) floating=true ;;
        --no-floating) floating=false ;;
        --create-dock) dock_action=create ;;
        --remove-dock) dock_action=remove ;;
        --hide-original) hide_original=true ;;
        --menu-position) menu_position="${2:?--menu-position needs start|end}"; shift ;;
        --autohide)
            if [[ "${2:-}" =~ ^(off|autohide|dodge)$ ]]; then autohide="$2"; shift; else autohide=dodge; fi ;;
        -h | --help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

cfg() { # key default
    kreadconfig6 --file "$kwinrc" --group Effect-vantage --key "$1" --default "$2"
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
if ! [[ "$size" =~ ^[0-9]+$ ]] || ((size < 16)); then echo "invalid DockSize: $size" >&2; exit 1; fi
for v in "$menu" "$favs"; do
    [[ "$v" == true || "$v" == false ]] || { echo "invalid boolean: $v" >&2; exit 1; }
done
[[ "$menu_position" == start || "$menu_position" == end ]] || { echo "invalid --menu-position: $menu_position" >&2; exit 1; }
# Panel thickness: icon size plus 4 px padding on each side.
thickness=$((size + 8))

dock_id_file="$state_dir/dock-panel-id"
dock_hiding_file="$state_dir/original-panel-hiding"
dock_id=""
[[ ! -f "$dock_id_file" ]] || dock_id="$(tr -dc '0-9' <"$dock_id_file")"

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
var dockId = "$dock_id";
var p = null;
var ps = panels();
for (var i = 0; i < ps.length && !p; i++) {
    if (wantId !== "") {
        if (String(ps[i].id) === wantId) p = ps[i];
        continue;
    }
    if (dockId !== "" && String(ps[i].id) === dockId) continue;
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
            w.writeConfig("launchers", launchers.split(",").filter(function (x) { return x !== ""; }));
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

# ---- second dock panel (--create-dock / --remove-dock) ----
dash_opacity() { case "$(cfg DashOpacity Translucent)" in Adaptive) echo adaptive ;; Opaque) echo opaque ;; *) echo translucent ;; esac; }
hiding_mode() { case "$autohide" in autohide) echo autohide ;; dodge) echo dodgewindows ;; *) echo none ;; esac; }

# Read-only: the original panel's hiding mode.
hiding_js() {
    pick_js
    echo 'print(p ? p.hiding : "");'
}

create_dock_js() { # $1 launchers (unused here, see launchers_js), $2 menu plugin ("" = no menu button), $3 original panel id
    local menu_js='if (menuPlugin !== "") dock.addWidget(menuPlugin);'
    cat <<EOF
var menuPlugin = "$(jsq "$2")";
var origId = "$3";
var dockId = "$dock_id";
var dock = null;
var ps = panels();
for (var i = 0; i < ps.length; i++) {
    if (dockId !== "" && String(ps[i].id) === dockId) dock = ps[i];
}
if (!dock) dock = new Panel;
dock.location = "$location";
dock.height = $thickness;
dock.floating = true;
dock.lengthMode = "fit";
dock.alignment = "center";
dock.hiding = "$(hiding_mode)";
dock.opacity = "$(dash_opacity)";
// Rebuild the content so a re-run always ends in the same layout (the dock holds only our widgets).
var old = dock.widgets();
for (var j = 0; j < old.length; j++) old[j].remove();
$([[ "$menu_position" == start ]] && echo "$menu_js")
var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("groupingStrategy", "1");
tasks.writeConfig("showOnlyCurrentDesktop", "false");
tasks.writeConfig("separateLaunchers", "false");
tasks.reloadConfig();
// "launchers" is written by launchers_js in a second pass: a fresh applet resets it while it starts.
$([[ "$menu_position" == end ]] && echo "$menu_js")
$([[ "$hide_original" == true ]] && echo 'for (var k = 0; k < ps.length; k++) { if (String(ps[k].id) === origId) ps[k].hiding = "autohide"; }')
print("DOCK " + dock.id);
EOF
}

# Second pass, run once the new applets are up: pin the launchers.
launchers_js() { # $1 launchers, $2 dock id
    cat <<EOF
var ps = panels();
for (var i = 0; i < ps.length; i++) {
    if (String(ps[i].id) !== "$2") continue;
    var ws = ps[i].widgets();
    for (var j = 0; j < ws.length; j++) {
        if (ws[j].type == "org.kde.plasma.icontasks") {
            ws[j].currentConfigGroup = ["General"];
            ws[j].writeConfig("launchers", "$(jsq "$1")".split(",").filter(function (x) { return x !== ""; }));
            ws[j].reloadConfig();
            print("launchers=" + ws[j].readConfig("launchers", ""));
        }
    }
}
EOF
}

remove_dock_js() { # $1 original panel id, $2 original hiding to restore ("" = leave alone)
    cat <<EOF
var dockId = "$dock_id";
var ps = panels();
for (var i = 0; i < ps.length; i++) {
    if (String(ps[i].id) === dockId) ps[i].remove();
    else if ("$2" !== "" && String(ps[i].id) === "$1") ps[i].hiding = "$2";
}
print("removed dock " + dockId);
EOF
}

# Sets dock_js, dock_orig_id, dock_orig_hiding, dock_launchers (not in a subshell, so they stick).
dock_plan_js() {
    local row lau plug
    row="$(psd "$(query_js)")"
    [[ "$row" != none ]] || { echo "no original panel found (use --panel ID)" >&2; exit 1; }
    IFS=$'\t' read -r dock_orig_id lau plug <<<"$row"
    dock_orig_hiding="$(psd "$(hiding_js)")"
    [[ "$favs" == true ]] || lau=""
    if [[ "$menu" == false ]]; then plug=""; else plug="${plug:-$default_menu_plugin}"; fi
    if [[ "$dock_action" == remove ]]; then
        [[ -n "$dock_id" ]] || { echo "no dock tracked in $dock_id_file" >&2; exit 1; }
        dock_js="$(remove_dock_js "$dock_orig_id" "$([[ ! -f "$dock_hiding_file" ]] || cat "$dock_hiding_file")")"
    else
        dock_launchers="$lau"
        dock_js="$(create_dock_js "$lau" "$plug" "$dock_orig_id")"
    fi
}

do_dock() {
    local js out
    dock_plan_js
    js="$dock_js"
    if [[ "$dry" == true ]]; then
        echo "dock: $dock_action; edge $location, thickness $thickness, floating, fit-content centered"
        echo "menu=$menu at $menu_position, favourites=$favs, autohide=$autohide, hide-original=$hide_original"
        echo "tracked dock id: ${dock_id:-none} ($dock_id_file)"
        [[ "$backup" != true ]] || echo "would back up $applets_rc to $state_dir"
        echo "--- JavaScript that would run ---"
        echo "$js"
        [[ "$dock_action" != create ]] || { echo "--- second pass, after 2 s ---"; launchers_js "$dock_launchers" "<new dock id>"; }
        return
    fi
    mkdir -p "$state_dir"
    [[ "$backup" != true ]] || do_backup
    if [[ "$dock_action" == create && "$hide_original" == true && ! -f "$dock_hiding_file" ]]; then
        printf '%s' "$dock_orig_hiding" >"$dock_hiding_file"
    fi
    out="$(psd "$js")"
    echo "$out"
    if [[ "$dock_action" == create ]]; then
        [[ "$out" == "DOCK "* ]] || { echo "dock creation failed" >&2; exit 1; }
        printf '%s\n' "${out#DOCK }" >"$dock_id_file"
        sleep 2
        psd "$(launchers_js "$dock_launchers" "${out#DOCK }")"
    else
        rm -f "$dock_id_file" "$dock_hiding_file"
    fi
}

do_backup() {
    [[ -f "$applets_rc" ]] || { echo "no $applets_rc to back up" >&2; exit 1; }
    mkdir -p "$state_dir"
    local dest
    dest="$state_dir/plasma-org.kde.plasma.desktop-appletsrc.$(date +%Y%m%d-%H%M%S)"
    cp -p "$applets_rc" "$dest"
    echo "backed up panel config to $dest"
}

latest_backup() {
    { compgen -G "$state_dir/plasma-org.kde.plasma.desktop-appletsrc.*" || true; } | sort | tail -n 1
}

# plasmashell rewrites the file from memory, so it must be stopped while we copy.
do_restore() {
    local src
    src="$(latest_backup)"
    [[ -n "$src" ]] || { echo "no backup in $state_dir (run with --backup first)" >&2; exit 1; }
    if [[ "$dry" == true ]]; then
        echo "would stop plasmashell, copy $src to $applets_rc, restart plasmashell"
        return
    fi
    cp -p "$applets_rc" "$applets_rc.pre-restore"
    kquitapp6 plasmashell || true
    sleep 2
    cp -p "$src" "$applets_rc"
    if systemctl --user is-enabled plasma-plasmashell.service >/dev/null 2>&1; then
        systemctl --user restart plasma-plasmashell.service
    else
        (kstart plasmashell >/dev/null 2>&1 &)
    fi
    echo "restored $src (previous file kept as $applets_rc.pre-restore)"
}

plan() {
    echo "DockEdge=$edge -> panel location $location"
    echo "DockSize=$size -> panel thickness $thickness"
    echo "MenuButton=$menu, ShowFavorites=$favs, floating=${floating:-unchanged}"
}

# --dry-run --restore: the restore branch only prints.
if [[ "$mode" == dry-run && "${restore_requested:-}" == true ]]; then mode=restore; fi

if [[ -n "$dock_action" && ( "$mode" == apply || "$mode" == dry-run ) ]]; then
    do_dock
    exit 0
fi

case "$mode" in
    restore)
        do_restore
        ;;
    inspect)
        [[ "$backup" != true ]] || do_backup
        psd "$(inspect_js)"
        ;;
    dry-run)
        plan
        echo "--- current panels (read-only) ---"
        psd "$(inspect_js)" || echo "plasmashell not reachable"
        [[ "$backup" != true ]] || echo "would back up $applets_rc to $state_dir"
        decide
        echo "--- JavaScript that would run ---"
        apply_js "$want_launchers" "$want_menu"
        ;;
    apply)
        [[ "$backup" != true ]] || do_backup
        decide
        psd "$(apply_js "$want_launchers" "$want_menu")"
        # Once shown again, the saved originals are no longer needed.
        [[ "$favs" == false ]] || rm -f "$launchers_file"
        [[ "$menu" == false ]] || rm -f "$menu_file"
        ;;
esac
