#!/usr/bin/env bash
# Render the Vantage effect in a throwaway nested KWin (own D-Bus session and config, dummy
# windows, no access to your real session or windows) and save screenshots.
# Usage: scripts/shoot.sh presets            -> screenshots/presets/<preset>-{overview,grid}.png
#        scripts/shoot.sh change <name> Key=Value ...
#                                            -> screenshots/changes/<name>-{before,after}-{overview,grid}.png
#                                               "before" is the default look, "after" has the keys applied. For a
#                                               change made in code, check out the old commit, run `one` for
#                                               "<name>-before", check out the new one and run `one` for "<name>-after".
#        scripts/shoot.sh one <out-prefix> [preset]
# Needs: kwin_wayland, dbus-run-session, spectacle, konsole, dolphin, qdbus6, kwriteconfig6.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mode="${1:?mode: presets | change <name> | one <prefix> [preset]}"
shift || true

if [[ "${VANTAGE_SHOOT_INNER:-}" != 1 ]]; then
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    export VANTAGE_SHOOT_INNER=1 VANTAGE_SHOOT_WORK="$work" VANTAGE_SHOOT_ROOT="$root"
    exec dbus-run-session -- "$0" "$mode" "$@"
fi

work="$VANTAGE_SHOOT_WORK"
export XDG_CONFIG_HOME="$work/config" XDG_DATA_HOME="$work/data" XDG_CACHE_HOME="$work/cache" XDG_STATE_HOME="$work/state"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME/kwin/effects" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"
ln -s "$root/effect" "$XDG_DATA_HOME/kwin/effects/vantage"
export VANTAGE_KWINRC="$XDG_CONFIG_HOME/kwinrc"
wallpapers="file:///usr/share/wallpapers/Air/contents/images/5120x2880.png,file:///usr/share/wallpapers/Air/contents/images/5120x2880.png,file:///usr/share/wallpapers/Air/contents/images/5120x2880.png"
cat >"$VANTAGE_KWINRC" <<EOF
[Plugins]
vantageEnabled=true
[Desktops]
Number=3
Rows=1
EOF
# There is no Plasma wallpaper in the nested session, so every workspace gets one explicitly;
# presets that reset the key (defaults.conf) must not remove it.
set_wallpapers() { kwriteconfig6 --file "$VANTAGE_KWINRC" --group Effect-vantage --key WorkspaceWallpapers -- "$wallpapers"; }
set_wallpapers

# Dark colours like the real session (the nested session has none of the user's theme).
cp /usr/share/color-schemes/BreezeDark.colors "$XDG_CONFIG_HOME/kdeglobals"

sock="vantage-shots-$$"
kwin_wayland --virtual --width 1920 --height 1080 --socket "$sock" >"$work/kwin.log" 2>&1 &
kwin_pid=$!
trap 'kill $kwin_pid 2>/dev/null || true; rm -rf "$work"' EXIT
for _ in $(seq 1 50); do [[ -S "${XDG_RUNTIME_DIR}/$sock" ]] && break; sleep 0.2; done
export WAYLAND_DISPLAY="$sock" QT_QPA_PLATFORM=wayland
sleep 2
konsole --separate >/dev/null 2>&1 &
sleep 2
dolphin --new-window "$root" >/dev/null 2>&1 &
sleep 3

shortcut() { qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "$1" >/dev/null; }
shot() { spectacle -b -n -f -o "$1" >/dev/null 2>&1; }
capture() { # out-prefix
    mkdir -p "$(dirname "$1")"
    shortcut VantageOverviewOpen; sleep 3; shot "$1-overview.png"; shortcut VantageOverview; sleep 2
    shortcut VantageGridOpen; sleep 3; shot "$1-grid.png"; shortcut VantageGrid; sleep 2
}
reload() { qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect vantage >/dev/null 2>&1 || true; sleep 1.5; }

case "$mode" in
    presets)
        for f in "$root"/presets/*.conf; do
            name="$(basename "$f" .conf)"
            "$root/scripts/apply-preset.sh" --file "$f" >/dev/null
            set_wallpapers
            reload
            capture "$root/screenshots/presets/$name"
        done ;;
    change)
        name="${1:?change <name> Key=Value ...}"; shift
        capture "$root/screenshots/changes/$name-before"
        for kv in "$@"; do kwriteconfig6 --file "$VANTAGE_KWINRC" --group Effect-vantage --key "${kv%%=*}" -- "${kv#*=}"; done
        reload
        capture "$root/screenshots/changes/$name-after" ;;
    verify)
        python3 "$root/scripts/verify-settings.py" ;;
    one)
        prefix="${1:?one <out-prefix> [preset]}"
        [[ -z "${2:-}" ]] || { "$root/scripts/apply-preset.sh" "$2" >/dev/null; set_wallpapers; reload; }
        capture "$prefix" ;;
esac
echo done
