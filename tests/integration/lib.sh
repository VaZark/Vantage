# SPDX-License-Identifier: GPL-2.0-or-later
# Helpers for the nested-KWin integration tests (sourced by run.sh).

PASSES=0
FAILS=0
SKIPS=0
CURRENT=""

kw() { qdbus6 org.kde.KWin "$@"; }
effects() { qdbus6 org.kde.KWin /Effects "$@"; }
shortcut() { qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "$1" >/dev/null; }
cfg_set() { kwriteconfig6 --file "$VANTAGE_KWINRC" --group "${3:-Effect-vantage}" --key "$1" -- "$2"; }
cfg_del() { kwriteconfig6 --file "$VANTAGE_KWINRC" --group "${2:-Effect-vantage}" --key "$1" --delete; }
reconfigure() {
    effects org.kde.kwin.Effects.reconfigureEffect vantage >/dev/null 2>&1 || true
    sleep 0.7
}
reload_effect() {
    effects org.kde.kwin.Effects.unloadEffect vantage >/dev/null 2>&1 || true
    sleep 1
    effects org.kde.kwin.Effects.loadEffect vantage >/dev/null 2>&1 || true
    sleep 1.5
}

kwin_ready() { effects org.kde.kwin.Effects.isEffectLoaded vantage 2>/dev/null | grep -q true; }

# until_true SECONDS CMD...: poll CMD every 0.2 s.
until_true() {
    local limit="$1" i
    shift
    for ((i = 0; i < limit * 5; i++)); do
        if "$@" >/dev/null 2>&1; then return 0; fi
        sleep 0.2
    done
    return 1
}

# The effect is "visible" while the overview or the grid is up (or animating).
is_active() { effects org.kde.kwin.Effects.activeEffects 2>/dev/null | grep -qx vantage; }
is_idle() { ! is_active; }

case_name() {
    CURRENT="$1"
}

pass() {
    PASSES=$((PASSES + 1))
    echo "ok - $CURRENT${1:+: $1}"
}
fail() {
    FAILS=$((FAILS + 1))
    echo "not ok - $CURRENT${1:+: $1}"
}
skip() {
    SKIPS=$((SKIPS + 1))
    echo "skip - $CURRENT${1:+: $1}"
}

# expect_active / expect_idle wait for the effect's state (opening and closing animate).
expect_active() {
    if until_true 4 is_active; then pass "$1"; else fail "${1:-} expected the effect to be showing"; fi
}
expect_idle() {
    if until_true 5 is_idle; then pass "$1"; else fail "${1:-} expected the effect to be hidden"; fi
}

assert_eq() { # actual expected message
    if [[ "$1" == "$2" ]]; then pass "$3"; else fail "$3 (got '$1', want '$2')"; fi
}
assert_contains() { # haystack needle message
    if grep -q -- "$2" <<<"$1"; then pass "$3"; else fail "$3 ('$2' not found)"; fi
}

# Leave the effect closed between cases.
reset_state() {
    if is_active; then
        shortcut VantageOverview
        until_true 5 is_idle || {
            shortcut VantageGrid
            until_true 5 is_idle || true
        }
    fi
}

finish() {
    echo "1..$((PASSES + FAILS + SKIPS))"
    echo "# pass $PASSES fail $FAILS skip $SKIPS"
    if ((FAILS > 0)); then
        echo "# KWin log tail:"
        tail -n 25 "$KWIN_LOG" | sed 's/^/#   /'
        exit 1
    fi
}

# ---- screenshots -------------------------------------------------------------------------------
SHOT_N=0
shot() { # prints the file name
    SHOT_N=$((SHOT_N + 1))
    local f="$WORK/shot-$SHOT_N.png"
    spectacle -b -n -f -o "$f" >/dev/null 2>&1
    echo "$f"
}
screen() { python3 -I "$ROOT/tests/integration/screen.py" "$@"; }
# what_is_showing: "idle", "overview" or "grid" (the effect's state from KWin, grid from the picture)
what_is_showing() {
    if is_idle; then
        echo idle
        return
    fi
    sleep 0.8 # let the opening animation finish
    local f
    f="$(shot)"
    if [[ "$(screen kind "$f")" == grid ]]; then echo grid; else echo overview; fi
}
expect_showing() { # want message
    local got=""
    for _ in 1 2 3 4 5 6 7 8; do
        got="$(what_is_showing)"
        [[ "$got" == "$1" ]] && break
        sleep 0.5
    done
    assert_eq "$got" "$1" "${2:-showing}"
}

# ---- client windows and Plasma ------------------------------------------------------------------
desktop_count() { qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count; }
desktops_are() { [[ "$(desktop_count)" == "$1" ]]; }
start_window() { # sets WIN_PID
    konsole --separate >/dev/null 2>&1 &
    WIN_PID=$!
}
stop_window() { kill "$WIN_PID" 2>/dev/null || true; wait "$WIN_PID" 2>/dev/null || true; }

# plasma_start: a Plasma shell of its own with one top panel holding the Vantage Launcher.
PLASMA_UP=0
plasma_start() {
    ((PLASMA_UP)) && return 0
    command -v plasmashell >/dev/null 2>&1 || return 1
    mkdir -p "$XDG_DATA_HOME/plasma/plasmoids"
    ln -sfn "$ROOT/plasmoid/vantage-launcher" "$XDG_DATA_HOME/plasma/plasmoids/io.github.vazark.vantage.launcher"
    plasmashell >"$WORK/plasmashell.log" 2>&1 &
    plasma_pid=$!
    until_true 40 plasma_ready || return 1
    # A fresh Plasma brings a default panel with Kickoff: remove it, so the Vantage Launcher is the only launcher.
    plasma_eval 'var ps = panels(); for (var i = 0; i < ps.length; i++) { ps[i].remove(); }' >/dev/null
    sleep 1
    plasma_eval 'var p = new Panel; p.location = "top"; p.height = 28; p.addWidget("io.github.vazark.vantage.launcher");' >/dev/null
    # A flat wallpaper keeps the screenshots simple: only the application grid is busy.
    plasma_eval "var ds = desktops(); for (var i = 0; i < ds.length; i++) { ds[i].wallpaperPlugin = 'org.kde.color'; ds[i].currentConfigGroup = ['Wallpaper', 'org.kde.color', 'General']; ds[i].writeConfig('Color', '#202428'); }" >/dev/null
    sleep 3
    PLASMA_UP=1
}
plasma_ready() { qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript 'print(panels().length)' >/dev/null; }
plasma_eval() { qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }
# Applets of every panel that provide a launcher menu, in panel order: "type id".
plasma_widgets() { plasma_eval 'var o="";var ps=panels();for(var i=0;i<ps.length;i++){var ws=ps[i].widgets();for(var j=0;j<ws.length;j++){o+=ws[j].type+" "+ws[j].id+"\n";}}print(o)'; }
# What bare Meta triggers in Plasma.
press_meta() { qdbus6 org.kde.kglobalaccel /component/plasmashell org.kde.kglobalaccel.Component.invokeShortcut "activate application launcher" >/dev/null; }
