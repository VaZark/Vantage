#!/usr/bin/env python3
"""One-time migration from the Super takeover (ADR 0006) to the native launcher (ADR 0028).

Idempotent; run by scripts/install.sh. It
  1. puts back the launcher keys the old takeover saved, if it saved any,
  2. unregisters the old `VantageSuper` kglobalaccel action (its stored Meta binding would
     compete with the launcher applet),
  3. deletes the unused OverviewUseSuper key from kwinrc.
Delete this script once no install can still carry a takeover.
SPDX-License-Identifier: GPL-2.0-or-later
"""
import json
import os
import subprocess
import sys

from gi.repository import Gio, GLib

ACTION_ID = ["plasmashell", "activate application launcher",
             "plasmashell", "Activate Application Launcher"]
STATE = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")),
                     "vantage", "launcher-keys.json")


def call(method, params):
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    return bus.call_sync("org.kde.kglobalaccel", "/kglobalaccel", "org.kde.KGlobalAccel",
                         method, params, None, Gio.DBusCallFlags.NONE, 3000, None)


def main():
    if os.path.exists(STATE):
        with open(STATE) as fh:
            saved = json.load(fh)
        seqs = [([k, 0, 0, 0],) for k in saved]
        call("setForeignShortcutKeys", GLib.Variant("(asa(ai))", (ACTION_ID, seqs)))
        os.remove(STATE)
        print("restored the Plasma launcher's keys")
    try:
        call("unregister", GLib.Variant("(ss)", ("kwin", "VantageSuper")))
        print("unregistered the old VantageSuper action")
    except GLib.Error:
        pass  # not registered: nothing to do
    for group in ("Effect-vantage",):
        subprocess.run(["kwriteconfig6", "--file", "kwinrc", "--group", group,
                        "--key", "OverviewUseSuper", "--delete"], check=False)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except GLib.Error as err:
        print(f"kglobalaccel call failed: {err.message}", file=sys.stderr)
        sys.exit(1)
