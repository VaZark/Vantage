#!/usr/bin/env python3
"""Gnomify Super-key helper: a D-Bus service called by KWin's
[ModifierOnlyShortcuts] hook on a bare Super release (docs/decisions/0002).

Bus name org.gnomify.Helper, object /org/gnomify/Helper, method SuperPressed().
Uses Gio from python-gobject (no extra dependencies).
SPDX-License-Identifier: GPL-2.0-or-later
"""
import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))
import supertap  # noqa: E402

BUS_NAME = "org.gnomify.Helper"
OBJECT_PATH = "/org/gnomify/Helper"
OBJECT_PATH = "/org/gnomify/Helper"
INTROSPECTION = """
<node>
  <interface name="org.gnomify.Helper">
    <method name="SuperPressed"/>
  </interface>
</node>
"""

LAUNCHER = ["qdbus6", "org.kde.plasmashell", "/PlasmaShell",
            "org.kde.PlasmaShell.activateLauncherMenu"]
OVERVIEW = ["qdbus6", "org.kde.kglobalaccel", "/component/kwin",
            "org.kde.kglobalaccel.Component.invokeShortcut", "GnomifyOverview"]
# Grid and None both use the Plasma launcher until the effect has its own grid.
COMMANDS = {supertap.OVERVIEW: OVERVIEW, supertap.GRID: LAUNCHER, supertap.NONE: LAUNCHER}


def read_key(key):
    try:
        out = subprocess.run(
            ["kreadconfig6", "--file", "kwinrc", "--group", "Effect-gnomify", "--key", key],
            capture_output=True, text=True, timeout=2, check=False)
        return out.stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def run_action(action):
    try:
        subprocess.Popen(COMMANDS[action], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError as err:
        print(f"gnomify-helper: cannot run {COMMANDS[action][0]}: {err}", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--window-ms", type=int,
                        default=int(os.environ.get("GNOMIFY_SUPER_WINDOW_MS", 0)),
                        help="double-tap window in ms; overrides kwinrc SuperTapWindowMs")
    args = parser.parse_args()

    import gi
    gi.require_version("Gio", "2.0")
    from gi.repository import Gio, GLib

    def window_ms():
        if args.window_ms > 0:
            return args.window_ms
        value = read_key("SuperTapWindowMs")
        return int(value) if value.isdigit() and int(value) >= 100 else supertap.DEFAULT_WINDOW_MS

    def config():
        return (supertap.normalize(read_key("SuperTapAction"), supertap.DEFAULT_TAP),
                supertap.normalize(read_key("SuperDoubleAction"), supertap.DEFAULT_DOUBLE),
                window_ms())

    def schedule(ms, callback):
        def once():
            callback()
            return False
        return GLib.timeout_add(ms, once)

    tap = supertap.SuperTap(schedule, GLib.source_remove, run_action, config)
    loop = GLib.MainLoop()
    node = Gio.DBusNodeInfo.new_for_xml(INTROSPECTION)

    def on_call(conn, sender, path, iface, method, params, invocation):
        if method == "SuperPressed":
            tap.pressed()
        invocation.return_value(None)

    def on_bus(conn, name):
        conn.register_object(OBJECT_PATH, node.interfaces[0], on_call, None, None)

    Gio.bus_own_name(Gio.BusType.SESSION, BUS_NAME, Gio.BusNameOwnerFlags.NONE,
                     on_bus, None, lambda *_: loop.quit())
    loop.run()


if __name__ == "__main__":
    main()
