# SPDX-License-Identifier: GPL-2.0-or-later
"""Repository hygiene: the pieces that must stay in step with each other."""

import fnmatch
import json
import os
import re
import subprocess
import unittest

from tests.unit.common import ROOT, cfg


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, cwd=ROOT)


def tracked():
    out = git("ls-files")
    if out.returncode != 0:
        raise unittest.SkipTest("not a git checkout")
    return out.stdout.split()


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as fh:
        return fh.read()


class TrackedToolsTests(unittest.TestCase):
    def test_no_tracked_script_needs_an_ignored_file(self):
        files = tracked()
        ignored = []
        for f in files:
            if f.startswith(("scripts/", "settings/")) and os.path.isfile(os.path.join(ROOT, f)):
                for ref in re.findall(r"scripts/([A-Za-z0-9_.-]+\.(?:py|sh))", read(f)):
                    path = "scripts/" + ref
                    if path not in files and git("check-ignore", "-q", path).returncode == 0:
                        ignored.append("%s uses gitignored %s" % (f, path))
        self.assertEqual(ignored, [], "a fresh clone would break; track the file")

    def test_executable_scripts_have_shebang_and_spdx(self):
        for f in tracked():
            if f.startswith("scripts/") and f.endswith((".sh", ".py")):
                with self.subTest(file=f):
                    head = read(f)
                    self.assertTrue(head.startswith("#!"), "missing shebang")
                    self.assertIn("SPDX-License-Identifier", head)

    def test_qml_files_have_spdx(self):
        for f in tracked():
            if f.endswith(".qml"):
                with self.subTest(file=f):
                    self.assertIn("SPDX-License-Identifier", read(f)[:600])


class WorkspaceWindowTests(unittest.TestCase):
    def test_thumbnails_arrange_windows_like_the_overview(self):
        """Regression: thumbnails drew windows at their real geometry, spilling out of the tile."""
        tile = read("effect/contents/ui/WorkspaceTile.qml")
        self.assertIn("ExpoLayout {", tile)
        self.assertNotRegex(tile, r"(?m)^\s*x: window\.x")
        for name in ("WorkspaceTile", "WorkspaceBox", "WindowGrid"):
            self.assertIn("DesktopWindows {", read("effect/contents/ui/%s.qml" % name))


class MetadataTests(unittest.TestCase):
    def test_json_files_parse(self):
        for f in tracked():
            if f.endswith(".json"):
                with self.subTest(file=f):
                    json.loads(read(f))

    def test_package_ids_match_folder_names(self):
        effect = json.loads(read("effect/metadata.json"))["KPlugin"]["Id"]
        script = json.loads(read("script/metadata.json"))["KPlugin"]["Id"]
        self.assertEqual((effect, script), ("vantage", "vantage-script"))
        launcher = json.loads(read("plasmoid/vantage-launcher/metadata.json"))
        self.assertEqual(launcher["KPlugin"]["Id"], "io.github.vazark.vantage.launcher")
        self.assertIn("org.kde.plasma.launchermenu", launcher["X-Plasma-Provides"])

    def test_adr_numbers_are_unique_and_gapless(self):
        numbers = sorted(int(m.group(1)) for f in tracked() if (m := re.match(r"docs/decisions/(\d{4})-.+\.md$", f)))
        self.assertEqual(numbers, list(range(1, len(numbers) + 1)))

    def test_adrs_have_a_status(self):
        for f in tracked():
            if re.match(r"docs/decisions/\d{4}-", f):
                with self.subTest(file=f):
                    self.assertRegex(read(f), r"(?m)^Status: ")


class FeaturesTableTests(unittest.TestCase):
    def test_every_option_is_in_features_md(self):
        tokens = set(re.findall(r"`([A-Za-z0-9*]+)`", read("FEATURES.md")))
        internal = cfg.HIDDEN_KEYS | {"WorkspaceWallpaperOriginal"}
        keys = [e["key"] for e in cfg.parse_schema() + cfg.parse_schema(cfg.SCRIPT_SCHEMA)]
        missing = [k for k in keys if k not in internal and not any(fnmatch.fnmatchcase(k, t) for t in tokens)]
        self.assertEqual(missing, [], "add these options to a row of FEATURES.md")

    def test_features_md_names_no_removed_option(self):
        applet_schema = os.path.join(ROOT, "plasmoid", "vantage-launcher", "contents", "config", "main.xml")
        known = {
            e["key"] for e in cfg.parse_schema() + cfg.parse_schema(cfg.SCRIPT_SCHEMA) + cfg.parse_schema(applet_schema)
        }
        for token in set(re.findall(r"`([A-Z][A-Za-z0-9]+)`", read("FEATURES.md"))):
            if token in known or token == "Layout":
                continue
            self.assertTrue(
                any(fnmatch.fnmatchcase(k, token) for k in known) or False,
                "FEATURES.md names unknown option " + token,
            )


if __name__ == "__main__":
    unittest.main()


class QmlNameTests(unittest.TestCase):
    def test_no_property_shares_a_name_with_a_function(self):
        # A function and a property of one name shadow each other: OverviewDock had both `showMenu`
        # (MenuButton) and a showMenu() function, so a right click on a dock icon did nothing.
        ui = os.path.join(ROOT, "effect", "contents", "ui")
        clashes = []
        for name in sorted(os.listdir(ui)):
            if not name.endswith(".qml"):
                continue
            with open(os.path.join(ui, name), encoding="utf-8") as fh:
                text = fh.read()
            props = set(re.findall(r"^\s*(?:readonly |required |default )*property\s+[\w.<>]+\s+(\w+)", text, re.M))
            funcs = set(re.findall(r"^\s*function\s+(\w+)\s*\(", text, re.M))
            clashes += [f"{name}: {n}" for n in sorted(props & funcs)]
        self.assertEqual(clashes, [])


class TileTemplateTests(unittest.TestCase):
    def read(self, name):
        with open(os.path.join(ROOT, "effect", "contents", "ui", name), encoding="utf-8") as fh:
            return fh.read()

    def test_every_tile_is_one_square_with_a_one_line_name(self):
        grid = self.read("AppGrid.qml")
        self.assertIn("readonly property real tightW: tightH", grid)
        self.assertNotIn("tileWFactor", grid)
        cell = self.read("AppCell.qml")
        self.assertIn("maximumLineCount: cell.expanded ? 3 : 1", cell)
        self.assertNotIn("cell.isFolder ? block.width", cell)

    def test_folder_preview_is_a_fixed_grid_of_slots(self):
        # A short folder must not be re-centred: the grid always spans the 3x3 area.
        tile = self.read("AppFolderTile.qml")
        self.assertIn("anchors.fill: parent", tile)
        self.assertIn("columns: tile.side", tile)
        self.assertNotIn("anchors.centerIn", tile)


class FolderPopupTests(unittest.TestCase):
    def test_popup_hugs_its_rows(self):
        # One row of apps gives a 3x1 dialog; it must not be padded to a square.
        with open(os.path.join(ROOT, "effect", "contents", "ui", "FolderLayer.qml"), encoding="utf-8") as fh:
            text = fh.read()
        self.assertIn("height: title.height + gridH + dotsH + 3 * pad", text)
        self.assertNotIn("popup.side", text)

    def test_popup_reserves_the_dots_row_only_with_several_pages(self):
        # PagedGrid subtracts host.dotsHeight from its height; the popup reserves the row only for
        # a folder with several pages, so the host must report the same value or a one-page folder
        # (Music Production: two apps) is clipped at the bottom.
        with open(os.path.join(ROOT, "effect", "contents", "ui", "FolderLayer.qml"), encoding="utf-8") as fh:
            text = fh.read()
        self.assertIn("readonly property real dotsHeight: popup.dotsH", text)
