# SPDX-License-Identifier: GPL-2.0-or-later
"""settings/vantage_config.py: set, reset, validate, reset-all with a preset and its backup."""

import glob
import os
import unittest

from tests.unit.common import SandboxCase, cfg, read_key, run, write_key


class ValidateTests(unittest.TestCase):
    def entry(self, key):
        return next(e for e in cfg.parse_schema() if e["key"] == key)

    def test_bool(self):
        cfg.validate(self.entry("ShowSearch"), "true")
        with self.assertRaises(ValueError):
            cfg.validate(self.entry("ShowSearch"), "yes")

    def test_int_range(self):
        e = self.entry("GridFolderColumns")
        cfg.validate(e, "4")
        for bad in ("1", "11", "x", "3.5"):
            with self.assertRaises(ValueError, msg=bad):
                cfg.validate(e, bad)

    def test_enum(self):
        e = self.entry("DockOverflow")
        cfg.validate(e, "Scroll")
        with self.assertRaises(ValueError):
            cfg.validate(e, "scroll")


class LabelSpacingTests(unittest.TestCase):
    """GridLabelGap / GridTilePadding: today's look is the default, and one range guards both."""

    def entry(self, key):
        return next(e for e in cfg.parse_schema() if e["key"] == key)

    def test_defaults_are_gnome_shells(self):
        # gnome-shell _app-grid.scss: .overview-tile padding is $base_padding * 2 = 12 px and the
        # icon-to-label spacing is $base_padding = 6 px.
        self.assertEqual(self.entry("GridLabelGap")["default"], "6")
        self.assertEqual(self.entry("GridTilePadding")["default"], "12")

    def test_label_size_default_matches_gnome(self):
        # GNOME Shell labels are 11 pt; KDE's interface font is 10 pt, so 110 %.
        self.assertEqual(self.entry("GridLabelSize")["default"], "110")

    def test_range(self):
        for key in ("GridLabelGap", "GridTilePadding"):
            cfg.validate(self.entry(key), "0")
            cfg.validate(self.entry(key), "32")
            for bad in ("-1", "33", "x"):
                with self.assertRaises(ValueError, msg=f"{key}={bad}"):
                    cfg.validate(self.entry(key), bad)


class SetResetTests(SandboxCase):
    def test_set_then_reset_key(self):
        cfg.set_value("GridPadding", "120", reload=False)
        self.assertEqual(read_key("GridPadding"), "120")
        cfg.set_value("GridPadding", None, reload=False)
        self.assertEqual(read_key("GridPadding", default="gone"), "gone")

    def test_reading_the_file_directly_matches_kreadconfig6(self):
        # The pages read ~100 settings per load; one parse of the file replaces a process per setting.
        for key, value in {"GridFoldersFile": " a b\\c ", "DockEdge": "Left", "GridPadding": "120"}.items():
            write_key(key, value)
            self.assertEqual(cfg._kread(cfg.EFFECT_GROUP, key, "dflt"), read_key(key, default="dflt"), key)
        self.assertEqual(cfg._kread(cfg.EFFECT_GROUP, "NotSet", "dflt"), "dflt")

    def test_bad_value_writes_nothing(self):
        with self.assertRaises(ValueError):
            cfg.set_value("GridPadding", "9999", reload=False)
        self.assertEqual(read_key("GridPadding", default="gone"), "gone")

    def test_unknown_key(self):
        with self.assertRaises(KeyError):
            cfg.set_value("NoSuchKey", "1", reload=False)

    def test_script_keys_are_mirrored(self):
        cfg.set_value("DynamicWorkspaces", "false", reload=False)
        self.assertEqual(read_key("DynamicWorkspaces", group=cfg.SCRIPT_GROUP), "false")

    def test_list_json_reports_current_values(self):
        write_key("DockMaxIcons", "7")
        row = next(r for r in cfg.list_json() if r["key"] == "DockMaxIcons")
        self.assertEqual(str(row["value"]), "7")


class ResetAllTests(SandboxCase):
    def test_reset_all_removes_every_key_and_backs_up(self):
        write_key("GridPadding", "50")
        write_key("DockOverflow", "Scroll")
        cfg.reset_all(reload=False)
        self.assertEqual(read_key("GridPadding", default="gone"), "gone")
        self.assertEqual(read_key("DockOverflow", default="gone"), "gone")
        backups = glob.glob(os.path.join(os.environ["XDG_STATE_HOME"], "vantage", "reset-backup-*.conf"))
        self.assertEqual(len(backups), 1)
        with open(backups[0], encoding="utf-8") as fh:
            text = fh.read()
        self.assertIn("GridPadding=50", text)
        self.assertIn("DockOverflow=Scroll", text)

    def test_reset_all_then_preset(self):
        write_key("GridPadding", "50")
        cfg.reset_all(reload=False, preset="flat-windows")
        self.assertEqual(read_key("GridPadding", default="gone"), "gone")
        with open(os.path.join(cfg.ROOT, "presets", "flat-windows.conf"), encoding="utf-8") as fh:
            first = next(ln for ln in fh if ln.strip() and not ln.startswith("#"))
        key, _, value = first.strip().partition("=")
        self.assertEqual(read_key(key), value)

    def test_unknown_preset_changes_nothing(self):
        write_key("GridPadding", "50")
        with self.assertRaises(ValueError):
            cfg.reset_all(reload=False, preset="nope")
        self.assertEqual(read_key("GridPadding"), "50")

    def test_presets_list_excludes_defaults(self):
        names = cfg.presets()
        self.assertIn("gnome", names)
        self.assertNotIn("defaults", names)

    def test_cli_reset_all_and_presets(self):
        write_key("GridPadding", "50")
        out = run("python3", "settings/vantage_config.py", "presets")
        self.assertIn("gnome", out.stdout.split())
        res = run("python3", "settings/vantage_config.py", "reset-all", "--no-reload")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(read_key("GridPadding", default="gone"), "gone")


if __name__ == "__main__":
    unittest.main()
