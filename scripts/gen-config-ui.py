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
import vantage_config as cfg  # noqa: E402

# Layout is not shown: looks come from the individual settings, or from an imported settings file.
SKIP = {"WorkspaceWallpapers", "WorkspaceWallpaperOriginal", "GridFoldersFile", "SuperTapAction", "Layout"}

# Names shown to the user, where the key name alone reads badly.
LABELS = {
    "Layout": "Preset",
    "OverviewUseSuper": "Show the overview with the Super key",
    "SuperDoubleAction": "Pressing Super again shows",
    "Transition": "Transition style",
    "TransitionMs": "Transition duration",
    "AppGridTransitionMs": "Application grid duration",
    "WorkspaceSwitchMs": "Workspace switch duration",
    "WorkspaceSwitchTransition": "Workspace switch style",
    "PanelInOverview": "Panels in the overview",
    "ShowFavorites": "Show favourites",
    "MenuButton": "Show the menu button",
    "GridMinColumns": "Minimum columns", "GridMinRows": "Minimum rows",
    "GridShowFavoritesFirst": "Show favourites first", "GridIconSize": "Icon size",
    "GridScaleBasis": "Scale follows", "GridSearchAlign": "Short results are",
    "GridPageMarkers": "Show page markers", "GridAnimation": "Appears with",
    "GridFolders": "Enable folders", "GridFolderDim": "Dim the tiles behind a folder",
    "GridFolderOpacity": "Folder panel opacity", "GridMode": "Mode", "GridOrientation": "Direction",
    "GridShowWorkspaces": "Show workspace thumbnails", "GridWorkspacesPlacement": "Thumbnails sit",
    "GridWorkspaceScale": "Thumbnail size", "GridRowGap": "Row gap", "GridColumnGap": "Column gap",
    "GridColumns": "Columns", "GridRows": "Rows",
    "DockThumbnails": "Show window previews above running apps", "DockThumbnailSize": "Window preview size",
    "SearchMode": "Results show", "SearchIncludeWindows": "Include open windows",
}
# Words a label may drop because the heading of its section already says them.
PREFIXES = ("Overview dock ", "Grid dock ", "Dock ", "Workspace thumbnail ", "Workspace box ", "Search ")
AUTO_TEXT = {
    "GridColumns": "Fit the columns to the screen", "GridRows": "Fit the rows to the screen",
    "GridRowGap": "Spread the rows evenly", "GridColumnGap": "Spread the columns evenly",
    "AppGridTransitionMs": "Same as the overview",
}
ITEMS = {
    "Layout": {"Gnome": "Workspace strip and boxes", "Cosmic": "Flat windows", "Side": "Side strip"},
    "Transition": {"Gnome": "Staged", "Cosmic": "Simple"},
    "SuperDoubleAction": {"Overview": "Overview", "Grid": "Application grid", "None": "Nothing"},
    "PanelInOverview": {"Hidden": "None", "Overlay": "All panels", "TopBar": "Only the bar panel"},
}


def humanize(key):
    if key in LABELS:
        return LABELS[key]
    words = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", key).split(" ")
    text = " ".join([words[0]] + [w.lower() if len(w) > 1 else w for w in words[1:]])
    for prefix in PREFIXES:
        if text.startswith(prefix) and len(text) > len(prefix) + 2 and key not in ("DockEdge", "DockSize"):
            rest = text[len(prefix):]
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


def widget(e, plain=False):
    k, t = e["key"], e["type"]
    tip = "<property name=\"toolTip\"><string>%s</string></property>" % escape(e["label"])
    if t == "Bool":
        return ('<widget class="QCheckBox" name="kcfg_%s"><property name="text"><string>%s</string></property>%s</widget>'
                % (k, escape(humanize(k)), tip)), True
    if t == "Int":
        extra = ""
        for value, text in ([] if plain else special(e["label"])):
            if value == e.get("min", 0):
                extra = "<property name=\"specialValueText\"><string>%s</string></property>" % escape(text.capitalize())
        suf = unit(e)
        if suf:
            extra += "<property name=\"suffix\"><string>%s</string></property>" % suf
        return ('<widget class="QSpinBox" name="kcfg_%s">%s<property name="minimum"><number>%d</number></property>'
                '<property name="maximum"><number>%d</number></property>%s</widget>'
                % (k, tip, e.get("min", 0), e.get("max", 9999), extra)), False
    if t == "Enum":
        names = ITEMS.get(k, {})
        items = "".join("<item><property name=\"text\"><string>%s</string></property></item>"
                        % escape(names.get(c) or c[0] + re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", c[1:]).lower())
                        for c in e.get("choices", []))
        return '<widget class="QComboBox" name="kcfg_%s">%s%s</widget>' % (k, tip, items), False
    if k.endswith("Tint"):
        # A colour as #RRGGBB (KWin's generic settings page has no colour button).
        return ('<widget class="QLineEdit" name="kcfg_%s">%s<property name="inputMask"><string>\\#HHHHHH;_</string></property>'
                '<property name="maxLength"><number>7</number></property></widget>') % (k, tip), False
    return '<widget class="QLineEdit" name="kcfg_%s">%s</widget>' % (k, tip), False


def rows_layout(entries):
    """Settings with an Automatic switch (<Key>Auto) show the switch and the number side by
    side, the number greyed out while Automatic is on; no words inside the number box."""
    by_key = {e["key"]: e for e in entries if "key" in e}
    rows, connections, row = [], [], 0
    skip = set()
    for e in entries:
        k = e["key"]
        if k in skip:
            continue
        if k.endswith("Auto") and k[:-4] in by_key:
            num = by_key[k[:-4]]
            skip.add(num["key"])
            text = AUTO_TEXT.get(num["key"], "Follow the theme" if num["key"].startswith(("OverviewDock", "GridDock")) else "Automatic")
            tip = "<property name=\"toolTip\"><string>%s</string></property>" % escape(e["label"])
            check = ('<widget class="QCheckBox" name="kcfg_%s"><property name="text"><string>%s</string></property>%s</widget>'
                     % (k, escape(text), tip))
            numw, _ = widget(num, plain=True)
            # Two lines: the switch, then (indented, greyed out while it is on) the number.
            rows.append('<item row="%d" column="0" colspan="2">%s</item>' % (row, check))
            row += 1
            rows.append('<item row="%d" column="0"><widget class="QLabel" name="label_%s"><property name="text">'
                        '<string>%s:</string></property><property name="indent"><number>24</number></property></widget></item>'
                        % (row, num["key"], escape(humanize(num["key"]))))
            rows.append('<item row="%d" column="1">%s</item>' % (row, numw))
            connections.append((k, num["key"]))
        else:
            w, spans = widget(e)
            if spans:
                rows.append('<item row="%d" column="0" colspan="2">%s</item>' % (row, w))
            else:
                rows.append('<item row="%d" column="0"><widget class="QLabel" name="label_%s"><property name="text">'
                            '<string>%s:</string></property></widget></item>' % (row, k, escape(humanize(k))))
                rows.append('<item row="%d" column="1">%s</item>' % (row, w))
        row += 1
    form.connections.extend(connections)
    return '<layout class="QFormLayout">%s</layout>' % "".join(rows)


def form(entries):
    """The settings of a section. A sub-heading starts a block that can be collapsed with its
    heading button (toggled(bool) -> setVisible(bool) on the block, no code)."""
    blocks = [(None, [])]
    for e in entries:
        if "heading" in e:
            blocks.append((e["heading"], []))
        else:
            blocks[-1][1].append(e)
    items = []
    for title, es in blocks:
        if not es:
            continue
        inner = rows_layout(es)
        if title is None:
            items.append("<item>%s</item>" % inner)
            continue
        form.counter += 1
        n = form.counter
        items.append('<item><widget class="QToolButton" name="fold_%d"><property name="text"><string>\u25be %s</string></property>'
                     '<property name="checkable"><bool>true</bool></property><property name="checked"><bool>true</bool></property>'
                     '<property name="autoRaise"><bool>true</bool></property><property name="font"><font><bold>true</bold></font></property>'
                     '<property name="toolTip"><string>Click to collapse or expand</string></property></widget></item>' % (n, escape(title)))
        items.append('<item><widget class="QWidget" name="block_%d">%s</widget></item>' % (n, inner))
        form.folds.append((n))
    return '<layout class="QVBoxLayout">%s</layout>' % "".join(items)


form.counter = 0
form.folds = []
form.connections = []


def section(title, entries):
    """A heading with a divider, then the settings of the section (like the groups of the
    Desktop Effects list)."""
    head = ('<item><widget class="QLabel" name="head_%s"><property name="text"><string>%s</string></property>'
            '<property name="font"><font><bold>true</bold><pointsize>11</pointsize></font></property></widget></item>'
            '<item><widget class="Line" name="line_%s"><property name="orientation"><enum>Qt::Horizontal</enum></property>'
            '</widget></item>') % (re.sub(r"\W", "_", title), escape(title), re.sub(r"\W", "_", title))
    return head + '<item>%s</item>' % form(entries)


def page_widget(title, entries):
    """One page of the navigation: the section heading, a divider, then its settings."""
    name = re.sub(r"\W", "_", title)
    return ('<widget class="QWidget" name="page_%s"><layout class="QVBoxLayout">%s'
            '<item><spacer name="stretch_%s"><property name="orientation"><enum>Qt::Vertical</enum></property></spacer></item>'
            '</layout></widget>') % (name, section(title, entries), name)


def ui(cls, sections):
    """A navigation list on the left (a drawer of sections) and the page of the chosen section
    on the right; QUiLoader wires the list to the stacked pages from the <connections> below."""
    mini = '<property name="minimumSize"><size><width>720</width><height>560</height></size></property>'
    form.connections = []
    form.folds = []

    def switches():
        auto = "".join('<connection><sender>kcfg_%s</sender><signal>toggled(bool)</signal>'
                       '<receiver>kcfg_%s</receiver><slot>setDisabled(bool)</slot></connection>' % (a, n)
                       for a, n in form.connections)
        fold = "".join('<connection><sender>fold_%d</sender><signal>toggled(bool)</signal>'
                       '<receiver>block_%d</receiver><slot>setVisible(bool)</slot></connection>' % (n, n)
                       for n in form.folds)
        return auto + fold

    if len(sections) == 1:
        body = "".join(section(t, es) for t, es in sections)
        return ('<?xml version="1.0" encoding="UTF-8"?>\n<ui version="4.0"><class>%s</class>'
                '<widget class="QWidget" name="%s">%s<layout class="QVBoxLayout">%s'
                '<item><spacer name="stretch"><property name="orientation"><enum>Qt::Vertical</enum></property></spacer></item>'
                '</layout></widget><connections>%s</connections></ui>\n') % (cls, cls, mini, body, switches())
    items = "".join('<item><property name="text"><string>%s</string></property></item>' % escape(t)
                    for t, _ in sections)
    pages = "".join('<widget class="QWidget" name="holder_%d"><layout class="QVBoxLayout"><item>'
                    '<widget class="QScrollArea" name="scroll_%d"><property name="frameShape"><enum>QFrame::NoFrame</enum></property>'
                    '<property name="widgetResizable"><bool>true</bool></property>%s</widget></item></layout></widget>'
                    % (i, i, page_widget(t, es)) for i, (t, es) in enumerate(sections))
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<ui version="4.0"><class>%s</class>'
            '<widget class="QWidget" name="%s">%s<layout class="QVBoxLayout"><item>'
            '<widget class="QToolButton" name="navToggle"><property name="text"><string>\u2630 Sections</string></property>'
            '<property name="checkable"><bool>true</bool></property><property name="checked"><bool>true</bool></property>'
            '<property name="autoRaise"><bool>true</bool></property>'
            '<property name="toolTip"><string>Show or hide the list of sections</string></property></widget></item><item>'
            '<layout class="QHBoxLayout"><item>'
            '<widget class="QListWidget" name="nav"><property name="maximumSize"><size><width>180</width><height>16777215</height></size></property>'
            '<property name="currentRow"><number>0</number></property>%s</widget></item><item>'
            '<widget class="QStackedWidget" name="pages">%s</widget></item></layout></item></layout></widget>'
            '<connections><connection><sender>nav</sender><signal>currentRowChanged(int)</signal>'
            '<receiver>pages</receiver><slot>setCurrentIndex(int)</slot></connection>'
            '<connection><sender>navToggle</sender><signal>toggled(bool)</signal><receiver>nav</receiver>'
            '<slot>setVisible(bool)</slot></connection>%s</connections></ui>\n'
            ) % (cls, cls, mini, items, pages, switches())


def main():
    script_keys = {e["key"] for e in cfg.parse_schema(cfg.SCRIPT_SCHEMA)}
    groups = cfg.load_groups()
    schema = {e["key"]: e for e in cfg.parse_schema()}
    sections = []
    for name, items in groups.items():
        if name.startswith("_") or name in ("Hidden", "Behaviour"):
            continue
        rows = []
        for item in items:
            if item.startswith("#"):
                rows.append({"heading": item[1:]})
            elif item in schema and item not in script_keys and item not in SKIP and schema[item]["type"] != "StringList":
                rows.append(schema[item])
        if any("key" in r for r in rows):
            sections.append((name, rows))
    listed = {k for v in groups.values() if isinstance(v, list) for k in v if not k.startswith("#")}
    for k in schema:
        if k not in listed:
            print("warning: %s is in no section of groups.json" % k)
    with open(os.path.join(ROOT, "effect/contents/ui/config.ui"), "w") as f:
        f.write(ui("VantageEffectConfig", sections))

    order = groups.get("Behaviour", [])
    s_entries = sorted((e for e in cfg.parse_schema(cfg.SCRIPT_SCHEMA)
                        if e["key"] not in SKIP and e["type"] != "StringList"),
                       key=lambda e: order.index(e["key"]) if e["key"] in order else len(order))
    os.makedirs(os.path.join(ROOT, "script/contents/ui"), exist_ok=True)
    with open(os.path.join(ROOT, "script/contents/ui/config.ui"), "w") as f:
        f.write(ui("VantageScriptConfig", [("Behaviour", s_entries)]))
    print("effect sections:", [(t, len(es)) for t, es in sections], "script keys:", len(s_entries))


main()
