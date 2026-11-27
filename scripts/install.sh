#!/usr/bin/env bash
# Symlink the Gnomify effect (and script, once present) into the user's KWin dirs.
# Usage: scripts/install.sh [--uninstall | --enable-super | --disable-super]
#   --enable-super   point bare Super at the Gnomify helper (opt-in, backs up the old value)
#   --disable-super  restore the previous bare-Super binding
#   --apply-dock [opts]  run scripts/apply-dock.sh (dock options -> Plasma panel; see README)
#   --uninstall      remove links, helper files and restore the Super binding
# Test hook: GNOMIFY_NO_RELOAD=1 skips qdbus6/systemctl calls.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
effects_dir="$data_dir/kwin/effects"
scripts_dir="$data_dir/kwin/scripts"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/gnomify"
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
dbus_dir="$data_dir/dbus-1/services"
meta_backup="$state_dir/ModifierOnlyShortcuts-Meta.orig"
unset_marker="__UNSET__"
helper_meta="org.gnomify.Helper,/org/gnomify/Helper,org.gnomify.Helper,SuperPressed"

link() { # src dest
    mkdir -p "$(dirname "$2")"
    ln -sfn "$1" "$2"
    echo "linked $2 -> $1"
}

kwin_reconfigure() {
    [[ -n "${GNOMIFY_NO_RELOAD:-}" ]] || qdbus6 org.kde.KWin /KWin reconfigure || true
}

systemd_reload() {
    [[ -n "${GNOMIFY_NO_RELOAD:-}" ]] || systemctl --user daemon-reload || true
}

render() { # template dest
    mkdir -p "$(dirname "$2")"
    sed "s|@ROOT@|$root|g" "$1" >"$2"
}

enable_super() {
    mkdir -p "$state_dir"
    if [[ ! -f "$meta_backup" ]]; then
        # Keep the first backup so re-running never records our own value as "original".
        kreadconfig6 --file kwinrc --group ModifierOnlyShortcuts --key Meta --default "$unset_marker" >"$meta_backup"
        echo "backed up previous Meta value to $meta_backup"
    fi
    render "$root/helper/gnomify-helper.service" "$unit_dir/gnomify-helper.service"
    render "$root/helper/org.gnomify.Helper.service" "$dbus_dir/org.gnomify.Helper.service"
    systemd_reload
    kwriteconfig6 --file kwinrc --group ModifierOnlyShortcuts --key Meta "$helper_meta"
    kwin_reconfigure
    echo "bare Super now calls the Gnomify helper (starts on first use via D-Bus activation)"
}

disable_super() {
    if [[ -f "$meta_backup" ]]; then
        local old
        old="$(cat "$meta_backup")"
        if [[ "$old" == "$unset_marker" ]]; then
            kwriteconfig6 --file kwinrc --group ModifierOnlyShortcuts --key Meta --delete
        else
            kwriteconfig6 --file kwinrc --group ModifierOnlyShortcuts --key Meta "$old"
        fi
        rm -f "$meta_backup"
        kwin_reconfigure
        echo "restored previous Super binding"
    else
        echo "no Super backup found; leaving kwinrc untouched"
    fi
}

remove_helper_files() {
    [[ -n "${GNOMIFY_NO_RELOAD:-}" ]] || systemctl --user stop gnomify-helper.service 2>/dev/null || true
    rm -f "$unit_dir/gnomify-helper.service" "$dbus_dir/org.gnomify.Helper.service"
    systemd_reload
}

case "${1:-}" in
    --uninstall)
        disable_super
        remove_helper_files
        rm -f "$effects_dir/gnomify" "$scripts_dir/gnomify-script"
        echo "removed links"
        exit 0
        ;;
    --enable-super)
        enable_super
        exit 0
        ;;
    --disable-super)
        disable_super
        remove_helper_files
        exit 0
        ;;
    --apply-dock)
        shift
        exec "$root/scripts/apply-dock.sh" "$@"
        ;;
    "") ;;
    *)
        echo "unknown option: $1" >&2
        exit 2
        ;;
esac

link "$root/effect" "$effects_dir/gnomify"
if [[ -f "$root/script/metadata.json" ]]; then
    link "$root/script" "$scripts_dir/gnomify-script"
fi

echo "Enable with: kwriteconfig6 --file kwinrc --group Plugins --key gnomifyEnabled true"
echo "Then:        qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect gnomify"
echo "Optional:    scripts/install.sh --enable-super   (bare Super tap/double-tap; reversible)"
