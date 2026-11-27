#!/usr/bin/env python3
"""Change every setting of the effect, one at a time, and compare screenshots to see whether it
does anything visible. Runs inside the nested KWin of `scripts/shoot.sh verify` (own D-Bus
session, dummy windows), never in the real session. Writes docs/settings-verification.md.
Settings that cannot show in a still picture (motion, keys, search typing, scripts, panels that do not
exist in the nested session) are listed as not testable here, with the reason.
"""
import os
import subprocess
import sys
import time

from PIL import Image, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tweaks"))
import vantage_config as cfg  # noqa: E402

RC = os.environ["VANTAGE_KWINRC"]
TMP = os.environ.get("VANTAGE_SHOOT_WORK", "/tmp")

NOT_TESTABLE = {
    "EmptyWorkspaceOverview": "behaviour of the KWin script",
    "OneWindowPerApp": "behaviour of the KWin script",
    "DynamicWorkspaces": "behaviour of the KWin script",
    "WorkspaceWallpaperSync": "behaviour of the KWin script (real desktop wallpaper)",
    "WorkspaceWallpaperOriginal": "internal value",
    "WorkspaceWallpapers": "list; set per workspace by the test setup",
    "GridFoldersFile": "path of the folders file",
    "OverviewUseSuper": "key press, not a picture",
    "SuperTapAction": "key press, not a picture",
    "SuperDoubleAction": "key press, not a picture",
    "SuperInGridAction": "key press, not a picture",
    "TransitionMs": "motion", "TransitionEasing": "motion", "TransitionStagger": "motion",
    "Transition": "motion", "AppGridTransitionMs": "motion", "AppGridTransitionMsAuto": "motion",
    "WorkspaceSwitchTransition": "motion", "WorkspaceSwitchMs": "motion", "GridAnimation": "motion",
    "ScrollSpeed": "wheel input", "ScrollNatural": "wheel input",
    "SearchMode": "needs typed text", "SearchIncludeWindows": "needs typed text",
    "SearchMaxResults": "needs typed text",
    "PanelInOverview": "no Plasma panel in the nested session (tested in the real session)",
    "OverviewPanelOpacity": "no panel in the nested session", "GridPanelOpacity": "no panel in the nested session",
    "OverviewPanelTransparent": "no panel in the nested session", "GridPanelTransparent": "no panel in the nested session",
    "PanelTransparencyCutoff": "no panel in the nested session",
    "TopBarEdge": "panel script / mirror", "TopBarHeight": "panel script", "TopBarOpacity": "panel script",
    "DashOpacity": "panel script",
}


# Settings that only show when something else is on: tested with that precondition applied to the
# baseline as well, so "no change" means the setting itself does nothing there.
STRIP = {"ShowStripWithBoxes": "true"}
PRECONDITION = {
    "Placement": STRIP, "ShowWorkspaces": STRIP, "MiniWindows": STRIP,
    "WorkspaceThumbnailScale": STRIP, "WorkspaceThumbnailScaleAuto": STRIP, "WorkspaceThumbnailLabels": STRIP,
    "WorkspaceThumbnailCloseButton": STRIP, "WorkspaceThumbnailSpacing": STRIP, "WorkspaceThumbnailRadius": STRIP,
    "WorkspaceBackground": STRIP,
}
# A number is ignored while its Automatic switch is on, so test it with the switch off.
for _key in ("WorkspaceThumbnailScale",):
    PRECONDITION[_key] = {**STRIP, _key + "Auto": "false"}
for _key in ("GridColumns", "GridRows", "GridRowGap", "GridColumnGap"):
    PRECONDITION[_key] = {_key + "Auto": "false"}
# Minimum columns / rows only act when the icons would not fit: test with huge icons.
for _key in ("GridMinColumns", "GridMinRows"):
    PRECONDITION[_key] = {"GridIconSize": "128", "GridColumnsAuto": "true"}
CHOSEN = {"GridMinColumns": "10", "GridMinRows": "8", "WorkspaceThumbnailRadius": "30",
          "WorkspaceThumbnailLabels": "Number", "GridColumns": "3", "GridRows": "2"}


def sh(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True)


def set_key(key, value):
    if value is None:
        sh("kwriteconfig6", "--file", RC, "--group", "Effect-vantage", "--key", key, "--delete")
    else:
        sh("kwriteconfig6", "--file", RC, "--group", "Effect-vantage", "--key", key, "--", value)
    sh("qdbus6", "org.kde.KWin", "/Effects", "org.kde.kwin.Effects.reconfigureEffect", "vantage")
    time.sleep(1.5)


def shortcut(name):
    sh("qdbus6", "org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component.invokeShortcut", name)


def capture(view):
    path = os.path.join(TMP, "v.png")
    if view == "overview":
        shortcut("VantageOverviewOpen"); time.sleep(2.5)
    else:
        shortcut("VantageGridOpen"); time.sleep(2.5)
    sh("spectacle", "-b", "-n", "-f", "-o", path)
    img = Image.open(path).convert("RGB").resize((480, 270))
    shortcut("VantageOverview" if view == "overview" else "VantageGrid"); time.sleep(1.5)
    return img


def changed(a, b):
    diff = ImageChops.difference(a, b).convert("L")
    return sum(1 for p in diff.getdata() if p > 12) / (a.width * a.height)


def alternative(e):
    t = e["type"]
    if e["key"] in CHOSEN:
        return CHOSEN[e["key"]]
    if t == "Bool":
        return "false" if e["default"] == "true" else "true"
    if t == "Int":
        lo, hi, d = e.get("min", 0), e.get("max", 100), int(e["default"] or 0)
        for cand in (lo, hi, (lo + hi) // 2):
            if cand != d:
                return str(cand)
    if t == "Enum":
        ch = e.get("choices", [])
        cur = e["default"]
        return ch[(ch.index(cur) + 1) % len(ch)] if cur in ch else ch[0]
    if t == "String" and e["key"].endswith("Tint"):
        return "#ff3030"
    return None


def views_for(key):
    if key.startswith(("Grid", "AppGrid")) and not key.startswith(("GridDock", "GridPanel")):
        return ["grid"]
    if key.startswith("GridDock"):
        return ["grid"]
    if key.startswith("OverviewDock") or key.startswith(("Dock", "ShowOverviewDock", "MenuButton", "ShowFavorites")):
        return ["overview"]
    if key == "ShowGridDock":
        return ["grid"]
    return ["overview"]


def main():
    entries = cfg.parse_schema()
    only = [k for k in os.environ.get("VERIFY_ONLY", "").split(",") if k]
    if only:
        entries = [e for e in entries if e["key"] in only]
    time.sleep(1)
    base = {"overview": capture("overview"), "grid": capture("grid")}
    # noise floor: two captures of the same state
    again = {"overview": capture("overview"), "grid": capture("grid")}
    noise = max(changed(base["overview"], again["overview"]), changed(base["grid"], again["grid"]))
    bases = {(): base}
    rows = []
    for e in entries:
        key = e["key"]
        if key in NOT_TESTABLE:
            rows.append((key, "not testable", NOT_TESTABLE[key]))
            continue
        alt = alternative(e)
        if alt is None:
            rows.append((key, "not testable", "no alternative value"))
            continue
        pre = PRECONDITION.get(key, {})
        sig = tuple(sorted(pre.items()))
        for k, v in pre.items():
            set_key(k, v)
        if sig not in bases:
            bases[sig] = {"overview": capture("overview"), "grid": capture("grid")}
        set_key(key, alt)
        best = 0.0
        for view in views_for(key):
            best = max(best, changed(bases[sig][view], capture(view)))
        set_key(key, None)
        for k in pre:
            set_key(k, None)
        verdict = "visible" if best > max(noise * 3, 0.0003) else "NO CHANGE"
        rows.append((key, verdict, "%s -> %s: %.2f %% of the picture changed" % (e["default"], alt, best * 100)))
        print(key, verdict, flush=True)
    path = os.path.join(ROOT, "docs", "settings-verification.md")
    if only and os.path.exists(path):
        old = {l.split("|")[1].strip(): l for l in open(path).read().split("\n") if l.startswith("| ") and not l.startswith("| Setting")}
        for r in rows:
            old["%s" % r[0]] = "| %s | %s | %s |" % r
        order = [e["key"] for e in cfg.parse_schema()]
        lines = open(path).read().split("\n")
        head = lines[:lines.index("|---|---|---|") + 1]
        open(path, "w").write("\n".join(head + [old[k] for k in order if k in old]) + "\n")
        print("merged", len(rows), "rows")
        return
    out = ["# Settings verification", "",
           "Every setting changed one at a time in a throwaway nested session (dummy Konsole and Dolphin windows), "
           "overview and application grid compared with the defaults. Noise floor of two identical shots: %.3f %%. "
           "\"NO CHANGE\" means nothing visible in those two stills; it needs a look, because some settings only show "
           "in another situation (typing, hovering, more workspaces, real panels)." % (noise * 100), "",
           "| Setting | Result | Detail |", "|---|---|---|"]
    out += ["| %s | %s | %s |" % r for r in rows if r[1] != "not testable"]
    out += ["", "%d settings cannot show in a still picture (motion, keys, search typing, scripts, panels) and are not listed." %
            sum(1 for r in rows if r[1] == "not testable")]
    open(path, "w").write("\n".join(out) + "\n")
    print("written", path)


main()
