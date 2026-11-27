#!/usr/bin/env python3
"""Generate the System Settings pages (config.ui) from the KConfigXT schemas.

KWin's generic configuration module (kcm_kwin4_genericscripted, named in the packages'
metadata) shows contents/ui/config.ui under System Settings > Desktop Effects (the effect) and
> KWin Scripts (the script) and binds every `kcfg_<Key>` widget to the key of the same name in
contents/config/main.xml. This writes both files so a new setting only has to be added to the
schema; run it again and commit the result.

Usage: scripts/gen-config-ui.py
Settings the script reads are shown on the script's page only (the effect's copy would not
reach the script); lists (WorkspaceWallpapers) and internal keys are left out.
"""
import json
import os
import re
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tweaks"))
import gnomify_config as cfg  # noqa: E402

SKIP = {"WorkspaceWallpapers", "WorkspaceWallpaperOriginal", "GridFoldersFile"}


def humanize(key):
    return re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", key)


def special(label):
    return [(int(n), t.strip()) for n, t in re.findall(r"(?:^|[\s(,])(-?\d+) = ([^,;:)]+)", label)]


def widget(e):
    k, t = e["key"], e["type"]
    tip = "<property name=\"toolTip\"><string>%s</string></property>" % escape(e["label"])
    if t == "Bool":
        return ('<widget class="QCheckBox" name="kcfg_%s"><property name="text"><string>%s</string></property>%s</widget>'
                % (k, escape(humanize(k)), tip)), True
    if t == "Int":
        extra = ""
        for value, text in special(e["label"]):
            if value == e.get("min", 0):
                extra = "<property name=\"specialValueText\"><string>%s</string></property>" % escape(text.capitalize())
        return ('<widget class="QSpinBox" name="kcfg_%s">%s<property name="minimum"><number>%d</number></property>'
                '<property name="maximum"><number>%d</number></property>%s</widget>'
                % (k, tip, e.get("min", 0), e.get("max", 9999), extra)), False
    if t == "Enum":
        items = "".join("<item><property name=\"text\"><string>%s</string></property></item>" % escape(humanize(c))
                        for c in e.get("choices", []))
        return '<widget class="QComboBox" name="kcfg_%s">%s%s</widget>' % (k, tip, items), False
    return '<widget class="QLineEdit" name="kcfg_%s">%s</widget>' % (k, tip), False


def form(entries):
    rows = []
    for i, e in enumerate(entries):
        w, spans = widget(e)
        if spans:
            rows.append('<item row="%d" column="0" colspan="2">%s</item>' % (i, w))
        else:
            rows.append('<item row="%d" column="0"><widget class="QLabel" name="label_%s"><property name="text">'
                        '<string>%s:</string></property></widget></item>' % (i, e["key"], escape(humanize(e["key"]))))
            rows.append('<item row="%d" column="1">%s</item>' % (i, w))
    return '<layout class="QFormLayout">%s</layout>' % "".join(rows)


def page(title, entries, note=None):
    body = form(entries)
    if note:
        body = ('<layout class="QVBoxLayout"><item><widget class="QLabel" name="note"><property name="text"><string>%s'
                '</string></property><property name="wordWrap"><bool>true</bool></property></widget></item>'
                '<item>%s</item></layout>' % (escape(note), body.replace('<layout class="QFormLayout">', '<layout class="QFormLayout" name="f">', 1)))
        body = body.replace('<item><layout', '<item><layout', 1)
    return '<widget class="QWidget" name="page_%s"><attribute name="title"><string>%s</string></attribute>%s</widget>' % (
        re.sub(r"\W", "_", title), escape(title), body)


def ui(cls, tabs):
    pages = "".join(page(t, es, n) for t, es, n in tabs)
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<ui version="4.0"><class>%s</class>'
            '<widget class="QWidget" name="%s"><layout class="QVBoxLayout"><item>'
            '<widget class="QTabWidget" name="tabs">%s</widget></item></layout></widget></ui>\n') % (cls, cls, pages)


def main():
    script_keys = {e["key"] for e in cfg.parse_schema(cfg.SCRIPT_SCHEMA)}
    groups = cfg.load_groups()
    order = [g for g in groups if not g.startswith("_")] + ["Other"]
    by = {g: [] for g in order}
    for e in cfg.parse_schema():
        if e["key"] in SKIP or e["key"] in script_keys or e["type"] == "StringList":
            continue
        by[cfg.group_for(e["key"], groups)].append(e)
    tabs = [(g, by[g], None) for g in order if by[g]]
    with open(os.path.join(ROOT, "effect/contents/ui/config.ui"), "w") as f:
        f.write(ui("GnomifyEffectConfig", tabs))

    s_entries = [e for e in cfg.parse_schema(cfg.SCRIPT_SCHEMA)
                 if e["key"] not in SKIP and e["type"] != "StringList"]
    os.makedirs(os.path.join(ROOT, "script/contents/ui"), exist_ok=True)
    with open(os.path.join(ROOT, "script/contents/ui/config.ui"), "w") as f:
        f.write(ui("GnomifyScriptConfig", [("Behaviour", s_entries, None)]))
    print("effect tabs:", [(t, len(es)) for t, es, _ in tabs], "script keys:", len(s_entries))


main()
