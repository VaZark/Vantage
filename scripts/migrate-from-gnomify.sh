#!/usr/bin/env bash
# One-time migration of a Gnomify install to the new name, Vantage: moves the user's settings,
# app folders and state, re-links the packages, removes the old shortcut entries and rebuilds the
# top bar (its applet has a new id). Safe to run twice.
# Usage: scripts/migrate-from-gnomify.sh [--dry-run]
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dry=false
[[ "${1:-}" == "--dry-run" ]] && dry=true
run() { if $dry; then echo "would: $*"; else "$@"; fi; }
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
state="${XDG_STATE_HOME:-$HOME/.local/state}"

echo "== packages"
for old in "$data/kwin/effects/gnomify" "$data/kwin/scripts/gnomify-script" \
           "$data/plasma/plasmoids/io.github.vazark.gnomify.workspaceindicator" \
           "$data/applications/gnomify-tweaks.desktop"; do
    if [[ -e "$old" || -L "$old" ]]; then run rm -f "$old"; fi
done
if ! $dry; then
    "$root/scripts/install.sh" >/dev/null
    "$root/scripts/install.sh" --install-plasmoid >/dev/null
    "$root/scripts/install.sh" --install-tweaks >/dev/null
fi

echo "== app folders and state"
if [[ -d "$cfg/gnomify" && ! -e "$cfg/vantage" ]]; then run mv "$cfg/gnomify" "$cfg/vantage"; fi
if [[ -d "$state/gnomify" && ! -e "$state/vantage" ]]; then run mv "$state/gnomify" "$state/vantage"; fi

echo "== settings (kwinrc) and shortcuts (kglobalshortcutsrc)"
if ! $dry; then
python3 - "$cfg" <<'PY'
import os
import re
import subprocess
import sys

from gi.repository import Gio, GLib

cfg = sys.argv[1]
rc = os.path.join(cfg, "kwinrc")
groups = {"Effect-gnomify": "Effect-vantage", "Script-gnomify-script": "Script-vantage-script"}
flags = {"gnomifyEnabled": "vantageEnabled", "gnomify-scriptEnabled": "vantage-scriptEnabled"}

lines = open(rc).read().split("\n") if os.path.exists(rc) else []
section = None
for line in lines:
    m = re.match(r"\[(.+)\]$", line)
    if m:
        section = m.group(1)
    elif "=" in line and section:
        key, value = line.split("=", 1)
        if section in groups:
            subprocess.run(["kwriteconfig6", "--file", "kwinrc", "--group", groups[section], "--key", key, "--", value])
        elif section == "Plugins" and key in flags:
            subprocess.run(["kwriteconfig6", "--file", "kwinrc", "--group", "Plugins", "--key", flags[key], "--", value])

# Drop the old groups and flags (re-read: the writes above changed the file).
lines = open(rc).read().split("\n")
section, kept = None, []
for line in lines:
    m = re.match(r"\[(.+)\]$", line)
    if m:
        section = m.group(1)
    if section in groups:
        continue
    if section == "Plugins" and "=" in line and line.split("=", 1)[0] in flags:
        continue
    kept.append(line)
open(rc, "w").write("\n".join(kept))

# Old shortcut entries of the kwin component.
path = os.path.join(cfg, "kglobalshortcutsrc")
if os.path.exists(path):
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    section = None
    for line in open(path).read().split("\n"):
        m = re.match(r"\[(.+)\]$", line)
        if m:
            section = m.group(1)
        elif section == "kwin" and line.startswith("Gnomify"):
            name = line.split("=", 1)[0]
            try:
                bus.call_sync("org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel", "unregister",
                              GLib.Variant("(ss)", ("kwin", name)), None, Gio.DBusCallFlags.NONE, 3000, None)
            except Exception as e:
                print("could not unregister", name, e)
PY
fi

echo "== top bar (the applet has a new id)"
if [[ -f "$state/vantage/topbar-panel-id" ]] && ! $dry; then
    "$root/scripts/apply-topbar.sh" --create || echo "top bar not rebuilt (is plasmashell running?)"
fi
echo "done. Log out and in so KWin loads the effect under its new name; scripts/super-takeover.py status shows who owns Super."
