#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Write every Vantage setting as a preset-style file (Key=Value, one per line).

Usage: scripts/dump-config.py [--defaults | --current] [--save] [--group Effect-vantage]
  --defaults  the schema defaults only (what a fresh install uses)
  --current   the schema defaults overlaid with what kwinrc holds (default)
  --save      write to ~/.local/state/vantage/config-<time>.conf instead of stdout
The output is a valid input for scripts/apply-preset.sh --file, so a dump can be restored.
Keys are read from effect/contents/config/main.xml, so new settings show up by themselves.
"""

import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.realpath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "settings"))
import vantage_config as cfg  # noqa: E402


def main(argv):
    mode = "current"
    save = False
    group = cfg.EFFECT_GROUP
    it = iter(argv)
    for a in it:
        if a == "--defaults":
            mode = "defaults"
        elif a == "--current":
            mode = "current"
        elif a == "--save":
            save = True
        elif a == "--group":
            group = next(it)
        else:
            print(__doc__)
            return 0 if a in ("-h", "--help") else 2
    lines = ["# Vantage settings (%s, %s)" % (mode, time.strftime("%Y-%m-%d %H:%M"))]
    for e in cfg.parse_schema():
        value = e["default"]
        if mode == "current":
            r = subprocess.run(
                ["kreadconfig6", "--file", cfg.KWINRC, "--group", group, "--key", e["key"], "--default", e["default"]],
                capture_output=True,
                text=True,
            )
            value = cfg._normalize(e, r.stdout.strip())
        elif e["type"] == "Bool":
            value = cfg._normalize(e, value)
        lines.append("%s=%s" % (e["key"], value))
    text = "\n".join(lines) + "\n"
    if save:
        state = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")), "vantage")
        os.makedirs(state, exist_ok=True)
        path = os.path.join(state, "config-%s.conf" % time.strftime("%Y%m%d-%H%M%S"))
        with open(path, "w") as f:
            f.write(text)
        print(path)
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
