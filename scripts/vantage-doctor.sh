#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Check the live Plasma session for the things that make Super or the panel pill stop working.
# Changes nothing, except that the last check opens the overview once and closes it again (a
# passing run therefore proves Super opens it, not only that the pieces are installed).
# Exit status 1 when a check fails.
# Usage: scripts/vantage-doctor.sh [--no-probe]    --no-probe skips the open/close check
# Test hooks (used by tests/unit/test_doctor.py): VANTAGE_DOCTOR_FIXTURE=<dir> reads canned
# command output from files instead of asking KWin and plasmashell.
# No -e on purpose: a failing check is reported and the run goes on, so one problem never hides the others.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fixture="${VANTAGE_DOCTOR_FIXTURE:-}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
fails=0
probe=true
[[ "${1:-}" != --no-probe ]] || probe=false

ok() { printf 'PASS  %s\n' "$1"; }
bad() {
    printf 'FAIL  %s\n' "$1"
    [[ -z "${2:-}" ]] || printf '      %s\n' "$2"
    fails=$((fails + 1))
}
warn() { printf 'WARN  %s\n' "$1"; }

# ask NAME CMD...: canned output in fixture mode, the real command otherwise.
ask() {
    local name="$1"
    shift
    if [[ -n "$fixture" ]]; then
        cat "$fixture/$name" 2>/dev/null
    else
        "$@" 2>/dev/null
    fi
}

# 1. The effect is switched on and loaded in KWin.
enabled="$(kreadconfig6 --file "${VANTAGE_KWINRC:-kwinrc}" --group Plugins --key vantageEnabled --default false)"
[[ -n "$fixture" ]] && enabled="$(cat "$fixture/enabled" 2>/dev/null || echo false)"
if [[ "$enabled" == true ]]; then ok "effect is enabled (vantageEnabled=true)"; else bad "effect is not enabled" "scripts/install.sh --enable"; fi

loaded="$(ask loaded qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.isEffectLoaded vantage)"
if [[ "$loaded" == true ]]; then
    ok "effect is loaded in KWin"
else
    bad "effect is not loaded in KWin" "qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage"
fi

# 2. It answers to its shortcuts (registered in kglobalaccel).
names="$(ask shortcuts qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.shortcutNames)"
for n in VantageOverview VantageOverviewOpen VantageGrid VantageGridOpen VantageLauncherActivate; do
    if grep -qx "$n" <<<"$names"; then ok "shortcut $n is registered"; else bad "shortcut $n is not registered" "reload the effect: unloadEffect vantage, then loadEffect vantage"; fi
done

# 3. The effect points at this checkout (a stale or broken link loads nothing).
link="$data/kwin/effects/vantage"
if [[ -n "$fixture" ]]; then
    :
elif [[ -L "$link" ]]; then
    if [[ "$(readlink -f "$link")" == "$root/effect" ]]; then ok "effect link points at this checkout"; else warn "effect link points at $(readlink -f "$link"), not $root/effect"; fi
else
    bad "no effect link at $link" "scripts/install.sh"
fi

# 4. Exactly one launcher on the panels, and it is the Vantage Launcher.
widgets="$(ask widgets qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
    'var o="";var ps=panels();for(var i=0;i<ps.length;i++){var ws=ps[i].widgets();for(var j=0;j<ws.length;j++){o+=ps[i].id+" "+ws[j].id+" "+ws[j].type+"\n";}}print(o)')"
launchers="$(sort -u <<<"$widgets" | grep -E ' (org\.kde\.plasma\.(kickoff|kickerdash|kicker|simplemenu|launcher)|io\.github\.vazark\.vantage\.launcher)$' || true)"
mine="$(grep -c 'io.github.vazark.vantage.launcher$' <<<"$launchers" || true)"
others="$(grep -v 'io.github.vazark.vantage.launcher$' <<<"$launchers" | sed '/^$/d' || true)"
if [[ -z "$widgets" ]]; then
    warn "could not read the panels (is plasmashell running?)"
elif ((mine == 0)); then
    bad "the Vantage Launcher is not on any panel" "add it (Edit Mode > Add Widgets) in place of Kickoff; Super does nothing for Vantage without it"
else
    ok "the Vantage Launcher is on a panel"
    if [[ -n "$others" ]]; then
        bad "another launcher shares the panels with it, Plasma may send Super to that one" \
            "$(sed 's/^\([0-9]*\) \([0-9]*\) \(.*\)$/panel \1 widget \2 (\3)/' <<<"$others" | paste -sd ';' - | sed 's/;/; /g')"
    else
        ok "no other launcher on the panels"
    fi
fi

# 5. The KWin script runs when dynamic workspaces or the empty-workspace overview are wanted.
if [[ -z "$fixture" ]]; then
    want="$(kreadconfig6 --file kwinrc --group Script-vantage-script --key DynamicWorkspaces --default true)"
    script="$(kreadconfig6 --file kwinrc --group Plugins --key vantage-scriptEnabled --default false)"
    if [[ "$want" == true && "$script" != true ]]; then
        bad "DynamicWorkspaces is on but the Vantage script is off" "scripts/install.sh --enable"
    else
        ok "script setting matches DynamicWorkspaces"
    fi
fi

# 6. Super works end to end: Plasma's launcher action (what a bare Super press triggers) must open
# the effect. Skipped when the overview is already open, so the check never closes it under you.
effect_active() { qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.activeEffects 2>/dev/null | grep -qx vantage; }
invoke() { qdbus6 org.kde.kglobalaccel "/component/$1" org.kde.kglobalaccel.Component.invokeShortcut "$2" >/dev/null 2>&1; }
# wait_for active|idle: poll for up to 3 s (opening and closing animate).
wait_for() {
    local _
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
        if effect_active; then [[ "$1" == active ]] && return 0; else [[ "$1" == idle ]] && return 0; fi
        sleep 0.2
    done
    return 1
}
if [[ -n "$fixture" ]]; then
    # Canned result: "opens", "silent" (nothing happens) or "busy" (already open).
    case "$(cat "$fixture/probe" 2>/dev/null || true)" in
    opens) ok "Super opens the effect" ;;
    silent) bad "Super does not open the effect" "Plasma's launcher action did nothing" ;;
    busy) warn "the overview is open, Super check skipped" ;;
    esac
elif [[ "$probe" == true && "$loaded" == true ]]; then
    if effect_active; then
        warn "the overview is open, Super check skipped"
    else
        invoke plasmashell "activate application launcher"
        if wait_for active; then
            ok "Super opens the effect"
            # The tap may have opened the overview or the grid; close whichever it is.
            invoke kwin VantageOverview
            wait_for idle || { invoke kwin VantageGrid; wait_for idle || warn "could not close the overview again, press Super or Esc"; }
        else
            bad "Super does not open the effect" "Plasma's launcher action did nothing: check the Vantage Launcher is the panel launcher, then reload the effect"
        fi
    fi
fi

echo
if ((fails > 0)); then
    echo "$fails check(s) failed"
    exit 1
fi
echo "all checks passed"
