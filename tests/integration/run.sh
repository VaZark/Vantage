#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Integration tests: the real effect and script in a throwaway nested KWin (own D-Bus session,
# own config, virtual 1920x1080 output), driven over D-Bus. Never touches your session.
# Usage: tests/integration/run.sh [case-file ...]   (default: every tests/integration/cases/*.sh)
# Env:   VANTAGE_IT_KEEP=1 keeps the work dir and prints its path; VANTAGE_IT_PLASMA=0 skips plasmashell.
# Needs: kwin_wayland, dbus-run-session, qdbus6, kwriteconfig6, spectacle (screenshots), konsole.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
here="$root/tests/integration"

if [[ "${VANTAGE_IT_INNER:-}" != 1 ]]; then
    for tool in kwin_wayland dbus-run-session qdbus6 kwriteconfig6 kreadconfig6; do
        command -v "$tool" >/dev/null 2>&1 || {
            echo "SKIP: $tool not installed" >&2
            exit 0
        }
    done
    work="$(mktemp -d /tmp/vantage-it.XXXXXX)"
    export VANTAGE_IT_INNER=1 VANTAGE_IT_WORK="$work"
    rc=0
    dbus-run-session -- "$0" "$@" >"$work/out.log" 2>&1 || rc=$?
    # TAP lines only; the whole log (D-Bus and portal noise included) when something failed.
    grep -E '^(ok|not ok|skip|1\.\.|# )' "$work/out.log" || true
    if ((rc != 0)); then
        echo "# --- full log: $work/out.log (kept) ---"
        sed -n '1,60p' "$work/out.log" | grep -v -E '^(dbus-daemon|$)' | sed 's/^/#   /' | head -40
        exit $rc
    fi
    if [[ "${VANTAGE_IT_KEEP:-}" == 1 ]]; then echo "kept $work"; else rm -rf "$work"; fi
    exit 0
fi

work="$VANTAGE_IT_WORK"
export XDG_CONFIG_HOME="$work/config" XDG_DATA_HOME="$work/data" XDG_CACHE_HOME="$work/cache" XDG_STATE_HOME="$work/state"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME/kwin/effects" "$XDG_DATA_HOME/kwin/scripts" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"
ln -s "$root/effect" "$XDG_DATA_HOME/kwin/effects/vantage"
ln -s "$root/script" "$XDG_DATA_HOME/kwin/scripts/vantage-script"
export VANTAGE_KWINRC="$XDG_CONFIG_HOME/kwinrc"
cat >"$VANTAGE_KWINRC" <<RC
[Plugins]
vantageEnabled=true
vantage-scriptEnabled=true
[Desktops]
Number=1
Rows=1
[Script-vantage-script]
DynamicWorkspaces=false
EmptyWorkspaceOverview=false
RC
cp /usr/share/color-schemes/BreezeDark.colors "$XDG_CONFIG_HOME/kdeglobals" 2>/dev/null || true
printf '[Daemon]\nAutolock=false\nLockOnResume=false\n' >"$XDG_CONFIG_HOME/kscreenlockerrc"
unset XDG_SESSION_ID XDG_SESSION_PATH SESSION_MANAGER

sock="vantage-it-$$"
export KWIN_LOG="$work/kwin.log"
DBUS_SYSTEM_BUS_ADDRESS=unix:path=/nonexistent kwin_wayland --virtual --width 1920 --height 1080 --socket "$sock" >"$KWIN_LOG" 2>&1 &
kwin_pid=$!
plasma_pid=""
cleanup() {
    [[ -z "$plasma_pid" ]] || kill "$plasma_pid" 2>/dev/null || true
    jobs -p | xargs -r kill 2>/dev/null || true
    kill "$kwin_pid" 2>/dev/null || true
}
trap cleanup EXIT
for _ in $(seq 1 50); do [[ -S "${XDG_RUNTIME_DIR}/$sock" ]] && break; sleep 0.2; done
export WAYLAND_DISPLAY="$sock" QT_QPA_PLATFORM=wayland
export WORK="$work" ROOT="$root"

# shellcheck source=tests/integration/lib.sh
source "$here/lib.sh"

# Wait for KWin's D-Bus service and the effect.
until_true 30 kwin_ready || {
    echo "FAIL: nested KWin did not start"
    cat "$KWIN_LOG"
    exit 1
}
sleep 1

if (($# > 0)); then cases=("$@"); else cases=("$here"/cases/*.sh); fi
for f in "${cases[@]}"; do
    # shellcheck disable=SC1090
    source "$f"
done
finish
