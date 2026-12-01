#!/usr/bin/env python3
"""Give the desktop panels a theme, fixed-colour or transparent background, reversibly.

Plasma panels have no colour setting of their own: their background is the Plasma theme's
widgets/panel-background SVG. This writes a small theme "vantage-panel" (only that SVG, in
its three opacity variants; everything else falls back to the default theme) from the stock
one and selects it. Theme mode selects the theme that was active before. The overview's own
panel background is a separate setting (OverviewPanelBackground / GridPanelBackground).
Keys read from [Effect-vantage] in kwinrc: DesktopPanelBackground (Theme; Apps uses the colour
scheme's window colour from kdeglobals instead of DesktopPanelTint), DesktopPanelTint (#232629),
DesktopPanelOpacity (85), DesktopPanelShadow (true). Re-run after changing the colour scheme.
SPDX-License-Identifier: GPL-2.0-or-later

Usage: apply-panel-look.py [--dry-run]
"""

import argparse
import gzip
import json
import os
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

for _prefix, _uri in (
    ("", "http://www.w3.org/2000/svg"),
    ("inkscape", "http://www.inkscape.org/namespaces/inkscape"),
    ("sodipodi", "http://sodipodi.sourceforge.net/DTD/sodipodi-0.dtd"),
    ("xlink", "http://www.w3.org/1999/xlink"),
):
    ET.register_namespace(_prefix, _uri)

NAME = "vantage-panel"
HOME = os.path.expanduser("~")
THEME_DIR = os.path.join(os.environ.get("XDG_DATA_HOME", HOME + "/.local/share"), "plasma/desktoptheme", NAME)
STATE = os.path.join(os.environ.get("XDG_STATE_HOME", HOME + "/.local/state"), "vantage", "desktop-theme.json")
STOCK = "/usr/share/plasma/desktoptheme/default/widgets/panel-background.svgz"
VARIANTS = ["widgets", "translucent/widgets", "opaque/widgets"]


def read(group, key, default, file="kwinrc"):
    out = subprocess.run(
        ["kreadconfig6", "--file", file, "--group", group, "--key", key, "--default", default],
        capture_output=True,
        text=True,
        check=True,
    )
    return out.stdout.strip()


# The stock theme draws a 1 px line of the same colour along each edge on top of the body, so the
# edge is more opaque than the rest and looks like a shadow line (or a hairline over the overview).
EDGE_LINES = ("path1337", "path1671", "path1785", "path1902")


def hide_shadows(svg):
    root = ET.fromstring(svg)
    for el in root.iter():
        if el.tag.endswith("defs"):
            continue
        ident = el.get("id", "")
        if ident in EDGE_LINES or (ident.startswith("shadow-") and el in list(root)):
            el.set("style", "display:none")
    return ET.tostring(root, encoding="unicode")


def build(mode, tint, opacity, shadow=True):
    with gzip.open(STOCK, "rt") as fh:
        svg = fh.read()
    # Plasma replaces the stylesheet with this id by the colour scheme's colours; renaming it
    # keeps the colours below.
    svg = svg.replace('id="current-color-scheme"', 'id="vantage-fixed-scheme"')
    svg = re.sub(
        r"(\.ColorScheme-Background\s*\{\s*)color:[^;]*;\s*stop-color:[^;]*;",
        r"\1color:%s; stop-color:%s;" % (tint, tint),
        svg,
    )
    alpha = 0 if mode == "Transparent" else opacity / 100
    svg = svg.replace("opacity:0.85;fill:currentColor", "opacity:%g;fill:currentColor" % alpha)
    if mode == "Transparent" or not shadow:  # Transparent casts none; DesktopPanelShadow=false removes it
        svg = hide_shadows(svg)
    return svg


def plasma_theme():
    return read("Theme", "name", "default", "plasmarc")


def select(name):
    subprocess.run(["plasma-apply-desktoptheme", name], check=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    mode = read("Effect-vantage", "DesktopPanelBackground", "Theme")
    tint = read("Effect-vantage", "DesktopPanelTint", "#232629")
    opacity = int(read("Effect-vantage", "DesktopPanelOpacity", "85"))
    shadow = read("Effect-vantage", "DesktopPanelShadow", "true") != "false"
    if mode == "Apps":
        r, g, b = (int(v) for v in read("Colors:Window", "BackgroundNormal", "239,240,241", "kdeglobals").split(","))
        tint = "#%02x%02x%02x" % (r, g, b)
    if (
        mode not in ("Theme", "Apps", "Fixed", "Transparent")
        or not re.fullmatch(r"#[0-9a-fA-F]{6}", tint)
        or not 0 <= opacity <= 100
    ):
        sys.exit("invalid DesktopPanel* settings: %s %s %s" % (mode, tint, opacity))
    current = plasma_theme()
    print("panel background %s (tint %s, opacity %d); Plasma theme now: %s" % (mode, tint, opacity, current))
    if args.dry_run:
        return 0

    if mode == "Theme":
        if current != NAME:
            print("already following the theme; nothing to do")
            return 0
        previous = "default"
        if os.path.exists(STATE):
            with open(STATE) as fh:
                previous = json.load(fh).get("previous", "default")
        select(previous)
        print("selected Plasma theme", previous)
        return 0

    if current != NAME:  # remember the user's theme, never overwrite the first backup
        os.makedirs(os.path.dirname(STATE), exist_ok=True)
        with open(STATE, "w") as fh:
            json.dump({"previous": current}, fh)
    svg = build(mode, tint, opacity, shadow)
    for variant in VARIANTS:
        path = os.path.join(THEME_DIR, variant)
        os.makedirs(path, exist_ok=True)
        with gzip.open(os.path.join(path, "panel-background.svgz"), "wt") as fh:
            fh.write(svg)
    with open(os.path.join(THEME_DIR, "metadata.json"), "w") as fh:
        json.dump(
            {
                "KPlugin": {
                    "Id": NAME,
                    "Name": "Vantage panel background",
                    "Description": "Panel background written by Vantage (apply-panel-look.py)",
                    "Authors": [{"Name": "Vantage"}],
                    "License": "GPL-2.0-or-later",
                }
            },
            fh,
            indent=1,
        )
    select(NAME if current != NAME else "default")  # reselect to reload the changed files
    if current == NAME:
        select(NAME)
    print("selected Plasma theme", NAME)
    return 0


if __name__ == "__main__":
    sys.exit(main())
