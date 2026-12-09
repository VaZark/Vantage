#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Vantage config bridge: schema reader and kwinrc reader/writer.

The option list is read from effect/contents/config/main.xml at runtime, so keys
added to the schema show up in the UI with no change here.

Usage: vantage_config.py {list-json|sections-json|get KEY|set KEY VALUE|reset KEY|
       reset-all [PRESET]|presets|migrate-layout} [--no-reload]
Test hooks: VANTAGE_KWINRC=<file> uses another config file (and skips the KWin reload);
            VANTAGE_SCHEMA / VANTAGE_SCRIPT_SCHEMA override the schema paths.
"""

import json
import os
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.realpath(__file__))
ROOT = os.path.dirname(HERE)
SCHEMA = os.environ.get("VANTAGE_SCHEMA", os.path.join(ROOT, "effect/contents/config/main.xml"))
SCRIPT_SCHEMA = os.environ.get("VANTAGE_SCRIPT_SCHEMA", os.path.join(ROOT, "script/contents/config/main.xml"))
EFFECT_GROUP = "Effect-vantage"
SCRIPT_GROUP = "Script-vantage-script"
KWINRC = os.environ.get("VANTAGE_KWINRC", "kwinrc")
NS = "{http://www.kde.org/standards/kcfg/1.0}"


def _text(el, tag):
    child = el.find(NS + tag)
    return child.text.strip() if child is not None and child.text else None


def parse_schema(path=SCHEMA):
    entries = []
    for e in ET.parse(path).getroot().iter(NS + "entry"):
        item = {
            "key": e.get("name"),
            "type": e.get("type", "String"),
            "label": _text(e, "label") or e.get("name"),
            "default": _text(e, "default") or "",
        }
        choices = e.find(NS + "choices")
        if choices is not None:
            item["choices"] = [c.get("name") for c in choices.findall(NS + "choice")]
        for tag in ("min", "max"):
            v = _text(e, tag)
            if v is not None:
                item[tag] = int(v)
        entries.append(item)
    return entries


def group_for(key, groups):
    """The section a setting belongs to (exact key lists in groups.json)."""
    for name, items in groups.items():
        if name.startswith("_"):
            continue
        if key in items:
            return name
    return "Other"


def position(key, groups):
    """(section index, place in the section) so settings sort the way groups.json lists them."""
    for i, (_name, items) in enumerate(n for n in groups.items() if not n[0].startswith("_")):
        if key in items:
            return (i, items.index(key))
    return (len(groups), 0)


def load_groups():
    try:
        with open(os.path.join(HERE, "groups.json")) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def mirrored_keys():
    try:
        return {e["key"] for e in parse_schema(SCRIPT_SCHEMA)}
    except (OSError, ET.ParseError):
        return set()


_RC_CACHE = {}
_UNESCAPE = {"s": " ", "t": "\t", "r": "\r", "n": "\n", "\\": "\\"}


def _rc_path():
    if os.path.isabs(KWINRC):
        return KWINRC
    return os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), KWINRC)


def _rc_values():
    """kwinrc as {group: {key: value}}, parsed once per file version.

    Reading each key with kreadconfig6 took a process per setting (about 100 per page, over half a
    second); the file is plain INI, so one read answers them all.
    """
    path = _rc_path()
    try:
        stamp = os.stat(path).st_mtime_ns
    except OSError:
        return {}
    if _RC_CACHE.get("path") != (path, stamp):
        groups, group = {}, None
        with open(path, encoding="utf-8") as fh:
            for line in fh:
                line = line.rstrip("\n")
                if line.startswith("[") and line.endswith("]"):
                    group = groups.setdefault(line[1:-1], {})
                elif group is not None and "=" in line and not line.startswith("#"):
                    key, _, value = line.partition("=")
                    group[key] = re.sub(r"\\(.)", lambda m: _UNESCAPE.get(m.group(1), m.group(0)), value)
        _RC_CACHE.update(path=(path, stamp), groups=groups)
    return _RC_CACHE["groups"]


def _kread(group, key, default):
    return _rc_values().get(group, {}).get(key, default).strip()


def _normalize(entry, value):
    if entry["type"] == "Bool":
        return "true" if value.lower() in ("true", "1", "yes", "on") else "false"
    return value


def list_json():
    groups = load_groups()
    out = []
    for e in parse_schema():
        e = dict(e)
        e["value"] = _normalize(e, _kread(EFFECT_GROUP, e["key"], e["default"]))
        e["group"] = group_for(e["key"], groups)
        if e["group"] != "Hidden":
            out.append(e)
    out.sort(key=lambda e: position(e["key"], groups))
    return out


def validate(entry, value):
    t = entry["type"]
    if t == "Bool":
        if value not in ("true", "false"):
            raise ValueError("expected true or false")
    elif t == "Int":
        if not re.fullmatch(r"-?\d+", value):
            raise ValueError("expected an integer")
        n = int(value)
        if n < entry.get("min", -(2**31)) or n > entry.get("max", 2**31 - 1):
            raise ValueError("out of range")
    elif t == "Enum":
        if value not in entry.get("choices", []):
            raise ValueError("expected one of " + ", ".join(entry.get("choices", [])))


def reload_kwin(script_changed):
    """Tell KWin to re-read the effect config, and the script config if it changed."""
    if "VANTAGE_KWINRC" in os.environ:
        return
    subprocess.run(
        ["qdbus6", "org.kde.KWin", "/Effects", "org.kde.kwin.Effects.reconfigureEffect", "vantage"], capture_output=True
    )
    if script_changed:
        subprocess.run(["qdbus6", "org.kde.KWin", "/KWin", "reconfigure"], capture_output=True)


def _entry(key):
    for e in parse_schema():
        if e["key"] == key:
            return e
    raise KeyError("unknown key: " + key)


def _write(group, key, value):
    cmd = ["kwriteconfig6", "--file", KWINRC, "--group", group, "--key", key]
    subprocess.run(cmd + (["--delete"] if value is None else [value]), check=True)


def set_value(key, value, reload=True):
    """value None resets the key (deletes it so the schema default applies)."""
    entry = _entry(key)
    if value is not None:
        validate(entry, value)
    mirror = key in mirrored_keys()
    _write(EFFECT_GROUP, key, value)
    if mirror:
        _write(SCRIPT_GROUP, key, value)
    if reload:
        reload_kwin(mirror)


def presets():
    """Preset names (presets/*.conf) that can follow a reset; "defaults" is the reset itself."""
    d = os.path.join(ROOT, "presets")
    return (
        sorted(f[:-5] for f in os.listdir(d) if f.endswith(".conf") and f != "defaults.conf")
        if os.path.isdir(d)
        else []
    )


def backup_current():
    """Save the current values as a preset file, so a reset can be undone with apply-preset.sh --file."""
    import time

    state = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")), "vantage")
    os.makedirs(state, exist_ok=True)
    path = os.path.join(state, "reset-backup-%s.conf" % time.strftime("%Y%m%d-%H%M%S"))
    out = subprocess.run(
        [sys.executable, os.path.join(ROOT, "scripts", "dump-config.py"), "--current"],
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    with open(path, "w") as fh:
        fh.write(out)
    return path


def reset_all(reload=True, preset=None):
    """Back up, delete every key (schema defaults apply), then optionally apply a preset."""
    if preset is not None and preset not in presets():
        raise ValueError("no such preset: %s" % preset)
    backup_current()
    mirror = mirrored_keys()
    for e in parse_schema():
        _write(EFFECT_GROUP, e["key"], None)
        if e["key"] in mirror:
            _write(SCRIPT_GROUP, e["key"], None)
    if preset:
        subprocess.run([os.path.join(ROOT, "scripts", "apply-preset.sh"), preset], check=True, capture_output=True)
    if reload:
        reload_kwin(bool(mirror))


OLD_LAYOUT_KEYS = ("Layout", "Placement", "SearchPlacement", "GridWorkspacesPlacement", "OverviewAxis")


def _stack_names(stack):
    return list(dict.fromkeys(entry.split(":")[0].strip() for entry in stack.split(",")))


def _axis_migration(axis, stack):
    """The one-axis stack, with the workspaces as an entry of it, as a position per element."""
    horizontal = axis == "Horizontal"
    start, end = ("Left", "Right") if horizontal else ("Top", "Bottom")
    entries = {}
    for item in stack.split(","):
        name = item.split(":")[0].strip()
        entries.setdefault(name, item.strip())
    names = _stack_names(stack)
    at = names.index("Workspaces") if "Workspaces" in names else len(names)
    elements = STACKS["OverviewStack"]
    before = [n for n in names[:at] if n in elements]
    # Outermost first: those after the workspaces were listed from the inside out.
    after = [n for n in reversed(names[at + 1 :]) if n in elements]
    ordered = parse_stack(",".join(entries[n] for n in before + after), elements)
    # Margins were along the axis; now they are towards the edge and towards the centre.
    ordered = [(n, a, b) if n in after else (n, b, a) for n, b, a in ordered]
    edge = {n: end if n in after else start for n in elements}
    auto = {n: "Auto" if edge[n] == start else end for n in elements}
    return {
        "WorkspaceOrientation": "Vertical" if horizontal else "Horizontal",
        "ThumbnailsPosition": auto["Thumbnails"],
        "SearchPosition": edge["Search"],
        "DotsPosition": auto["Dots"],
        "OverviewStack": format_stack(ordered),
    }


def layout_migration(old, stack=""):
    """The settings that replace the retired layout settings (docs/decisions/0041).

    old: {key: stored value} for whichever OLD_LAYOUT_KEYS are set; stack: the stored OverviewStack.
    Returns the new values.
    """
    new = {}
    if "Layout" in old or "Placement" in old:
        layout, strip = old.get("Layout", "Gnome"), old.get("Placement", "Top")
        if layout == "Side":
            strip = "Right" if strip == "Right" else "Left"
        # The dots sat on the strip's edge; Cosmic had no strip, so there it moved only them.
        position = "Auto" if strip == "Top" else strip
        new.update(WorkspaceOrientation="Horizontal", ThumbnailsPosition=position, DotsPosition=position)
        if layout == "Cosmic":
            new.update(ShowWorkspaces="false", WorkspaceBoxes="false")
    if "SearchPlacement" in old:
        new["SearchPosition"] = old["SearchPlacement"]
    if not new and ("OverviewAxis" in old or "Workspaces" in _stack_names(stack)):
        new.update(_axis_migration(old.get("OverviewAxis", "Vertical"), stack))
    if "GridWorkspacesPlacement" in old:
        above = old["GridWorkspacesPlacement"] == "AboveSearch"
        order = ("Thumbnails", "Search", "Apps") if above else ("Search", "Apps", "Thumbnails")
        new["GridStack"] = format_stack([(e, 0, 0) for e in order])
    return new


def migrate_layout():
    """Rewrite retired layout settings in kwinrc; does nothing once they are gone."""
    stored = _rc_values().get(EFFECT_GROUP, {})
    old = {k: stored[k].strip() for k in OLD_LAYOUT_KEYS if stored.get(k, "").strip()}
    stack = stored.get("OverviewStack", "").strip()
    if not old and "Workspaces" not in _stack_names(stack):
        return
    new = layout_migration(old, stack)
    for key, value in new.items():
        _write(EFFECT_GROUP, key, value)
    for key in old:
        _write(EFFECT_GROUP, key, None)
    was = {**old, **({"OverviewStack": stack} if "OverviewStack" in new else {})}
    changes = ", ".join("%s=%s" % i for i in new.items()) or "nothing to carry over"
    print("migrated %s: %s" % (", ".join("%s=%s" % i for i in was.items()), changes))


def main(argv):
    reload = "--no-reload" not in argv
    args = [a for a in argv if a != "--no-reload"]
    try:
        if args[:1] == ["list-json"]:
            print(json.dumps(list_json()))
        elif args == ["sections-json"]:
            print(json.dumps(sections_json()))
        elif args[:1] == ["get"] and len(args) == 2:
            print(next(e["value"] for e in list_json() if e["key"] == args[1]))
        elif args[:1] == ["set"] and len(args) == 3:
            set_value(args[1], args[2], reload)
        elif args[:1] == ["reset"] and len(args) == 2:
            set_value(args[1], None, reload)
        elif args[:1] == ["reset-all"] and len(args) in (1, 2):
            reset_all(reload, args[1] if len(args) == 2 else None)
        elif args == ["migrate-layout"]:
            migrate_layout()
        elif args == ["presets"]:
            print("\n".join(presets()))
        else:
            print(__doc__, file=sys.stderr)
            return 2
    except (KeyError, ValueError, StopIteration, subprocess.CalledProcessError) as exc:
        print("error: %s" % exc, file=sys.stderr)
        return 1
    return 0


# ---- how settings are named and shown (shared by the settings pages) ----
HIDDEN_KEYS = {"WorkspaceWallpapers", "WorkspaceWallpaperOriginal", "GridFoldersFile", "DockPinsFile"}

# Names shown to the user, where the key name alone reads badly.
LABELS = {
    "SuperTapAction": "Super with nothing open",
    "SuperDoubleAction": "Super in the overview",
    "SuperInGridAction": "Super in the application grid",
    "Transition": "Transition style",
    "TransitionMs": "Transition duration",
    "AppGridTransitionMs": "Application grid duration",
    "WorkspaceSwitchMs": "Workspace switch duration",
    "WorkspaceSwitchTransition": "Workspace switch style",
    "PanelInOverview": "Panels in the overview",
    "WorkspaceBoxes": "Workspace backgrounds",
    # "Workspace background" would read as a twin of the line above.
    "WorkspaceBackground": "Backdrop",
    "ShowWorkspaces": "Show the thumbnail strip",
    "ShowWorkspaceDots": "Show workspace dots",
    "WorkspaceOrientation": "Workspaces run",
    "ThumbnailsPosition": "Thumbnail strip",
    "SearchPosition": "Search bar",
    "DotsPosition": "Workspace dots",
    "OverviewStack": "Outermost first",
    "ShowWorkspaceDots": "Show workspace dots",
    "WorkspaceDotsGap": "Dots gap",
    "DockEdge": "Dock edge",
    "ShowFavorites": "Show favourites",
    "MenuButton": "Show the menu button",
    "GridMinColumns": "Minimum columns",
    "GridMinRows": "Minimum rows",
    "GridShowFavoritesFirst": "Show favourites first",
    "GridHidePinned": "Hide apps pinned to the dock",
    "DesktopPanelBackground": "Desktop panel background",
    "DesktopPanelOpacity": "Apps / fixed background opacity",
    "DesktopPanelShadow": "Desktop panel shadow",
    "OverviewPanelBackground": "Panel background in the overview",
    "GridPanelBackground": "Panel background in the grid",
    "PanelBackgroundOpacity": "Translucent background opacity",
    "GridIconSize": "Icon size",
    "GridScaleBasis": "Scale follows",
    "GridSearchAlign": "Short results are",
    "GridPageMarkers": "Show page markers",
    "GridAnimation": "Appears with",
    "GridFolders": "Enable folders",
    "GridFolderDim": "Dim the tiles behind a folder",
    "GridFolderOpacity": "Folder panel opacity",
    "GridMode": "Mode",
    "GridOrientation": "Direction",
    "GridShowWorkspaces": "Show workspace thumbnails",
    "GridStack": "Elements in order",
    "GridShowSearch": "Show the search field",
    "GridWorkspaceScale": "Thumbnail size",
    "GridRowGap": "Row gap",
    "GridColumnGap": "Column gap",
    "GridColumns": "Columns",
    "GridRows": "Rows",
    "DockThumbnails": "Show window previews above running apps",
    "DockThumbnailSize": "Window preview size",
    "SearchMode": "Results show",
    "SearchIncludeWindows": "Include open windows",
}
# Words a label may drop because the heading of its section already says them.
PREFIXES = ("Overview dock ", "Grid dock ", "Dock ", "Workspace thumbnail ", "Workspace box ", "Search ")
AUTO_TEXT = {
    "GridIconSize": "Follow the screen size",
    "DockSize": "Follow the screen size",
    "GridColumns": "Fit the columns to the screen",
    "GridRows": "Fit the rows to the screen",
    "GridRowGap": "Spread the rows evenly",
    "GridColumnGap": "Spread the columns evenly",
    "AppGridTransitionMs": "Same as the overview",
}
# The elements of each stack setting, in default order.
STACKS = {
    "OverviewStack": {
        "Thumbnails": "Thumbnail strip",
        "Search": "Search bar",
        "Dots": "Workspace dots",
    },
    "GridStack": {"Search": "Search field", "Apps": "Applications", "Thumbnails": "Workspace thumbnails"},
}


def parse_stack(value, elements):
    """[(name, before, after)] of a "Name:before:after,..." setting; the effect reads it the same way."""

    def pixels(text):
        match = re.match(r"\s*\d+", text)
        return int(match.group()) if match else 0

    names = list(elements)
    entries = {}
    for item in value.split(","):
        name, before, after = (item.split(":") + ["", ""])[:3]
        if name.strip() in elements:
            entries.setdefault(name.strip(), (pixels(before), pixels(after)))
    order = list(entries)
    # A missing element goes where it stands by default (constants.js parseStack).
    for index, name in enumerate(names):
        if name not in entries:
            after = (i for i, other in enumerate(order) if names.index(other) > index)
            order.insert(next(after, len(order)), name)
    return [(name, *entries.get(name, (0, 0))) for name in order]


def format_stack(entries):
    return ",".join("%s:%d:%d" % entry for entry in entries)


ITEMS = {
    "WorkspaceOrientation": {"Horizontal": "Side by side", "Vertical": "One above the other"},
    "Transition": {"Gnome": "Staged", "Cosmic": "Simple"},
    "DesktopPanelBackground": {
        "Theme": "Follow the Plasma theme",
        "Apps": "Follow the colours of my apps",
        "Fixed": "A fixed colour",
        "Transparent": "Transparent",
    },
    "OverviewPanelBackground": {
        "Transparent": "None (only the widgets)",
        "Translucent": "Translucent, in the colour scheme's colours",
        "Panel": "The panel's own look",
    },
    "GridPanelBackground": {
        "Transparent": "None (only the widgets)",
        "Translucent": "Translucent, in the colour scheme's colours",
        "Panel": "The panel's own look",
    },
    "SuperTapAction": {"Overview": "Show the overview", "Grid": "Show the application grid", "None": "Do nothing"},
    "SuperDoubleAction": {"Grid": "Go to the application grid", "Close": "Close", "None": "Do nothing"},
    "SuperInGridAction": {"Close": "Close", "Overview": "Go back to the overview", "None": "Do nothing"},
    "PanelInOverview": {"Hidden": "None", "Overlay": "All panels", "Panel": "Only the panel"},
}


def humanize(key):
    if key in LABELS:
        return LABELS[key]
    words = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", key).split(" ")
    text = " ".join([words[0]] + [w.lower() if len(w) > 1 else w for w in words[1:]])
    for prefix in PREFIXES:
        if text.startswith(prefix) and len(text) > len(prefix) + 2 and key not in ("DockEdge", "DockSize"):
            rest = text[len(prefix) :]
            return rest[0].upper() + rest[1:]
    return text


def unit(e):
    k, label = e["key"], e["label"].lower()
    if k.endswith("Ms"):
        return " ms"
    if "pixel" in label or " px" in label:
        return " px"
    if "percent" in label or " %" in label:
        return " %"
    return ""


def special(label):
    return [(int(n), t.strip()) for n, t in re.findall(r"(?:^|[\s(,])(-?\d+) = ([^,;:)]+)", label)]


SECTION_ICONS = {
    "Overview": "view-grid",
    "Workspaces": "virtual-desktops",
    "Workspace thumbnails": "preferences-desktop-virtual",
    "Workspace dots": "view-more-horizontal-symbolic",
    "Search": "edit-find",
    "Dock": "dock-bottom",
    "Panels": "configure-toolbars",
    "Application grid": "view-app-grid-symbolic",
    "Animation": "preferences-desktop-effects",
    "Keys": "preferences-desktop-keyboard-shortcut",
    "Behaviour": "preferences-system-windows-behavior",
}


def _row(entry, value, groups):
    key = entry["key"]
    row = {
        "key": key,
        "type": entry["type"],
        "label": humanize(key),
        "tip": entry["label"],
        "value": value,
        "default": _normalize(entry, entry["default"]) if entry["type"] == "Bool" else entry["default"],
        "suffix": unit(entry),
    }
    if entry["type"] == "Int":
        row["min"], row["max"] = entry.get("min", 0), entry.get("max", 9999)
    if entry["type"] == "Enum":
        names = ITEMS.get(key, {})
        row["choices"] = [
            {"name": c, "text": names.get(c) or c[0] + re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", c[1:]).lower()}
            for c in entry.get("choices", [])
        ]
    if key in STACKS:
        row["type"] = "Stack"
        row["entries"] = [
            {"name": n, "text": STACKS[key][n], "before": b, "after": a} for n, b, a in parse_stack(value, STACKS[key])
        ]
    if entry["type"] == "String" and key.endswith("Tint"):
        row["type"] = "Color"
    return row


def sections_json():
    """The settings as the pages show them: sections, each with blocks (sub-headings)
    of rows. A setting with an Automatic switch is one row with both parts."""
    groups = load_groups()
    schema = {e["key"]: e for e in parse_schema()}
    script = {e["key"]: e for e in parse_schema(SCRIPT_SCHEMA)} if os.path.exists(SCRIPT_SCHEMA) else {}
    out = []
    for name, items in groups.items():
        if name.startswith("_") or name == "Hidden":
            continue
        blocks = [{"title": "", "rows": []}]
        i = 0
        while i < len(items):
            item = items[i]
            i += 1
            if item.startswith("#"):
                blocks.append({"title": item[1:], "rows": []})
                continue
            entry = schema.get(item) or script.get(item)
            if entry is None or item in HIDDEN_KEYS or entry["type"] == "StringList":
                continue
            val = _normalize(entry, _kread(EFFECT_GROUP, item, entry["default"]))
            if item.endswith("Auto") and i < len(items) and items[i] == item[:-4] and items[i] in schema:
                num = schema[items[i]]
                i += 1
                nval = _normalize(num, _kread(EFFECT_GROUP, num["key"], num["default"]))
                row = _row(num, nval, groups)
                row.update(
                    {
                        "kind": "auto",
                        "autoKey": item,
                        "autoValue": val,
                        "autoText": AUTO_TEXT.get(
                            num["key"],
                            "Follow the theme" if num["key"].startswith(("OverviewDock", "GridDock")) else "Automatic",
                        ),
                    }
                )
            else:
                row = _row(entry, val, groups)
                row["kind"] = "plain"
            blocks[-1]["rows"].append(row)
        blocks = [b for b in blocks if b["rows"]]
        if blocks:
            out.append({"name": name, "icon": SECTION_ICONS.get(name, "configure"), "blocks": blocks})
    return out


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
