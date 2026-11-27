#!/usr/bin/env python3
"""Vantage config bridge: schema reader and kwinrc reader/writer.

The option list is read from effect/contents/config/main.xml at runtime, so keys
added to the schema show up in the UI with no change here.

Usage: vantage_config.py {list-json|get KEY|set KEY VALUE|reset KEY|reset-all} [--no-reload]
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
    for i, (name, items) in enumerate(n for n in groups.items() if not n[0].startswith("_")):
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


def _kread(group, key, default):
    r = subprocess.run(["kreadconfig6", "--file", KWINRC, "--group", group, "--key", key, "--default", default],
                       capture_output=True, text=True, check=True)
    return r.stdout.strip()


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
        if n < entry.get("min", -2**31) or n > entry.get("max", 2**31 - 1):
            raise ValueError("out of range")
    elif t == "Enum":
        if value not in entry.get("choices", []):
            raise ValueError("expected one of " + ", ".join(entry.get("choices", [])))


def reload_kwin(script_changed):
    """Tell KWin to re-read the effect config, and the script config if it changed."""
    if "VANTAGE_KWINRC" in os.environ:
        return
    subprocess.run(["qdbus6", "org.kde.KWin", "/Effects", "org.kde.kwin.Effects.reconfigureEffect", "vantage"],
                   capture_output=True)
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


def reset_all(reload=True):
    mirror = mirrored_keys()
    for e in parse_schema():
        _write(EFFECT_GROUP, e["key"], None)
        if e["key"] in mirror:
            _write(SCRIPT_GROUP, e["key"], None)
    if reload:
        reload_kwin(bool(mirror))


def main(argv):
    reload = "--no-reload" not in argv
    args = [a for a in argv if a != "--no-reload"]
    try:
        if args[:1] == ["list-json"]:
            print(json.dumps(list_json()))
        elif args[:1] == ["get"] and len(args) == 2:
            print(next(e["value"] for e in list_json() if e["key"] == args[1]))
        elif args[:1] == ["set"] and len(args) == 3:
            set_value(args[1], args[2], reload)
        elif args[:1] == ["reset"] and len(args) == 2:
            set_value(args[1], None, reload)
        elif args == ["reset-all"]:
            reset_all(reload)
        else:
            print(__doc__, file=sys.stderr)
            return 2
    except (KeyError, ValueError, StopIteration, subprocess.CalledProcessError) as exc:
        print("error: %s" % exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
