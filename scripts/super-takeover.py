#!/usr/bin/env python3
"""Let Gnomify own the bare Super key, reversibly.

Plasma binds bare Meta to "activate application launcher" through
kglobalaccel. This removes only the Meta key from that action (Alt+F1 stays),
so Gnomify's own `Meta` shortcut handler can fire. `restore` puts the saved
keys back. SPDX-License-Identifier: GPL-2.0-or-later

Usage: super-takeover.py {take|restore|status} [--dry-run]
"""
import argparse
import json
import os
import sys

from gi.repository import Gio, GLib

KEY_META = 0x01000022  # Qt::Key_Meta, a bare Super press
ACTION_ID = ["plasmashell", "activate application launcher",
             "plasmashell", "Activate Application Launcher"]
STATE = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")),
                     "gnomify", "launcher-keys.json")


def call(method, params):
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    return bus.call_sync("org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel",
                         method, params, None, Gio.DBusCallFlags.NONE, 3000, None)


def get_keys():
    reply = call("shortcutKeys", GLib.Variant("(as)", (ACTION_ID,))).unpack()[0]
    return [seq[0][0] for seq in reply if seq[0] and seq[0][0]]


def set_keys(keys):
    seqs = [([k, 0, 0, 0],) for k in keys]
    call("setForeignShortcutKeys", GLib.Variant("(asa(ai))", (ACTION_ID, seqs)))


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("action", choices=["take", "restore", "status"])
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    current = get_keys()
    owned = KEY_META not in current
    if args.action == "status":
        print("Super: Gnomify" if owned else "Super: Plasma launcher")
        return 0

    if args.action == "take":
        if owned:
            print("already taken; nothing to do")
            return 0
        remaining = [k for k in current if k != KEY_META]
        print(f"launcher keys {current} -> {remaining}")
        if args.dry_run:
            return 0
        if not os.path.exists(STATE):  # never overwrite the first backup
            os.makedirs(os.path.dirname(STATE), exist_ok=True)
            with open(STATE, "w") as fh:
                json.dump(current, fh)
        set_keys(remaining)
        print("Plasma launcher no longer uses bare Super")
        return 0

    if not os.path.exists(STATE):
        print("no backup found; nothing to restore")
        return 0
    with open(STATE) as fh:
        saved = json.load(fh)
    print(f"launcher keys {current} -> {saved}")
    if args.dry_run:
        return 0
    set_keys(saved)
    os.remove(STATE)
    print("restored the Plasma launcher's keys")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except GLib.Error as err:
        print(f"kglobalaccel call failed: {err.message}", file=sys.stderr)
        sys.exit(1)
