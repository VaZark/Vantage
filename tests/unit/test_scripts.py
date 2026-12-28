# SPDX-License-Identifier: GPL-2.0-or-later
"""The user-facing shell scripts, run against a private kwinrc and config dir."""

import os
import shutil
import tarfile
import unittest

from tests.unit.common import RC, ROOT, SANDBOX, SandboxCase, read_key, run, write_key

SETTINGS = "scripts/vantage-settings.sh"
FOLDERS = os.path.join(os.environ["XDG_CONFIG_HOME"], "vantage", "app-folders.json")


def put_folders(text):
    os.makedirs(os.path.dirname(FOLDERS), exist_ok=True)
    with open(FOLDERS, "w", encoding="utf-8") as fh:
        fh.write(text)


class ExportImportTests(SandboxCase):
    def archive(self):
        return os.path.join(SANDBOX, "settings.tar.gz")

    def test_round_trip(self):
        write_key("GridPadding", "77")
        write_key("DynamicWorkspaces", "false", group="Script-vantage-script")
        put_folders('{"folders": ["a"]}')
        res = run(SETTINGS, "export", self.archive())
        self.assertEqual(res.returncode, 0, res.stderr)
        with tarfile.open(self.archive()) as tar:
            self.assertEqual(sorted(tar.getnames()), ["app-folders.json", "effect.conf", "script.conf"])
        write_key("GridPadding", "1")
        put_folders('{"folders": ["changed"]}')
        res = run(SETTINGS, "import", self.archive())
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(read_key("GridPadding"), "77")
        self.assertEqual(read_key("DynamicWorkspaces", group="Script-vantage-script"), "false")
        with open(FOLDERS, encoding="utf-8") as fh:
            self.assertIn('"a"', fh.read())
        kept = [f for f in os.listdir(os.path.dirname(FOLDERS)) if ".bak-" in f]
        self.assertEqual(len(kept), 1, "the replaced folders file is kept")

    def test_import_dry_run_changes_nothing(self):
        write_key("GridPadding", "77")
        run(SETTINGS, "export", self.archive())
        write_key("GridPadding", "1")
        res = run(SETTINGS, "import", self.archive(), "--dry-run")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(read_key("GridPadding"), "1")

    def test_import_rejects_other_archives(self):
        bogus = os.path.join(SANDBOX, "bogus.tar.gz")
        with tarfile.open(bogus, "w:gz") as tar:
            tar.add(RC if os.path.exists(RC) else __file__, arcname="other.txt")
        self.assertNotEqual(run(SETTINGS, "import", bogus).returncode, 0)
        self.assertNotEqual(run(SETTINGS, "import", os.path.join(SANDBOX, "missing.tgz")).returncode, 0)

    def test_export_without_folders_file(self):
        write_key("GridPadding", "5")
        res = run(SETTINGS, "export", self.archive())
        self.assertEqual(res.returncode, 0, res.stderr)
        with tarfile.open(self.archive()) as tar:
            self.assertNotIn("app-folders.json", tar.getnames())


class ResetCommandTests(SandboxCase):
    def test_reset_to_defaults(self):
        write_key("GridPadding", "77")
        res = run(SETTINGS, "reset")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(read_key("GridPadding", default="gone"), "gone")

    def test_reset_to_preset(self):
        write_key("GridPadding", "77")
        res = run(SETTINGS, "reset", "gnome")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(read_key("GridPadding", default="gone"), "gone")
        self.assertEqual(read_key("WorkspaceBoxes"), "false")

    def test_reset_unknown_preset_fails_and_keeps_settings(self):
        write_key("GridPadding", "77")
        self.assertNotEqual(run(SETTINGS, "reset", "nope").returncode, 0)
        self.assertEqual(read_key("GridPadding"), "77")

    def test_usage_on_unknown_command(self):
        self.assertEqual(run(SETTINGS, "frobnicate").returncode, 2)


class PresetScriptTests(SandboxCase):
    def test_apply_and_undo(self):
        write_key("DockEdge", "Left")
        res = run("scripts/apply-preset.sh", "gnome")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(read_key("DockEdge"), "Bottom")
        backups = [
            f
            for f in os.listdir(os.path.join(os.environ["XDG_STATE_HOME"], "vantage"))
            if f.startswith("preset-backup")
        ]
        self.assertEqual(len(backups), 1)
        undo = os.path.join(os.environ["XDG_STATE_HOME"], "vantage", backups[0])
        self.assertEqual(run("scripts/apply-preset.sh", "--file", undo).returncode, 0)
        self.assertEqual(read_key("DockEdge"), "Left")

    def test_list_shows_every_preset_file(self):
        out = run("scripts/apply-preset.sh", "--list").stdout.split()
        on_disk = sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "presets")) if f.endswith(".conf"))
        self.assertEqual(sorted(out), on_disk)

    def test_dry_run_and_unknown(self):
        res = run("scripts/apply-preset.sh", "gnome", "--dry-run")
        self.assertEqual(res.returncode, 0)
        self.assertEqual(read_key("DockEdge", default="gone"), "gone")
        self.assertNotEqual(run("scripts/apply-preset.sh", "nope").returncode, 0)


class InstallEnableTests(SandboxCase):
    def test_enable_writes_both_switches_and_is_idempotent(self):
        env = {"XDG_DATA_HOME": os.path.join(SANDBOX, "data")}
        for _ in range(2):
            res = run("scripts/install.sh", "--enable", env=env)
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertEqual(read_key("vantageEnabled", group="Plugins"), "true")
            self.assertEqual(read_key("vantage-scriptEnabled", group="Plugins"), "true")
        link = os.path.join(SANDBOX, "data", "kwin", "effects", "vantage")
        self.assertEqual(os.path.realpath(link), os.path.join(ROOT, "effect"))

    def test_install_does_not_migrate(self):
        write_key("TopBarEdge", "Left")
        env = {"XDG_DATA_HOME": os.path.join(SANDBOX, "data")}
        self.assertEqual(run("scripts/install.sh", env=env).returncode, 0)
        self.assertEqual(read_key("TopBarEdge"), "Left")

    def test_uninstall_removes_links(self):
        env = {"XDG_DATA_HOME": os.path.join(SANDBOX, "data")}
        run("scripts/install.sh", env=env)
        self.assertEqual(run("scripts/install.sh", "--uninstall", env=env).returncode, 0)
        self.assertFalse(os.path.lexists(os.path.join(SANDBOX, "data", "kwin", "effects", "vantage")))


class InstallTests(SandboxCase):
    def setUp(self):
        super().setUp()
        self.data = os.path.join(SANDBOX, "install-data")
        shutil.rmtree(self.data, ignore_errors=True)
        self.env = {"XDG_DATA_HOME": self.data}
        self.links = [
            os.path.join(self.data, "kwin", "effects", "vantage"),
            os.path.join(self.data, "kwin", "scripts", "vantage-script"),
            os.path.join(self.data, "plasma", "plasmoids", "io.github.vazark.vantage.launcher"),
        ]

    def test_installs_effect_script_and_launcher_together(self):
        res = run("scripts/install.sh", env=self.env)
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(
            [os.path.realpath(link) for link in self.links],
            [os.path.join(ROOT, d) for d in ("effect", "script", "plasmoid/vantage-launcher")],
        )
        self.assertIn("Vantage Launcher", res.stdout)

    def test_uninstall_removes_all_three_links(self):
        run("scripts/install.sh", env=self.env)
        res = run("scripts/install.sh", "--uninstall", env=self.env)
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual([os.path.lexists(link) for link in self.links], [False] * 3)

    def test_uninstall_removes_retired_leftovers_only(self):
        apps = os.path.join(self.data, "applications")
        plasmoids = os.path.join(self.data, "plasma", "plasmoids")
        os.makedirs(apps)
        os.makedirs(plasmoids)
        for name in ("vantage-tweaks.desktop", "other.desktop"):
            with open(os.path.join(apps, name), "w", encoding="utf-8") as fh:
                fh.write("[Desktop Entry]\n")
        for name in ("workspaceindicator", "power"):
            os.symlink(SANDBOX, os.path.join(plasmoids, "io.github.vazark.vantage." + name))
        res = run("scripts/install.sh", "--uninstall", env=self.env)
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual((os.listdir(apps), os.listdir(plasmoids)), (["other.desktop"], []))

    def test_the_separate_plasmoid_option_is_gone(self):
        self.assertEqual(run("scripts/install.sh", "--install-plasmoid", env=self.env).returncode, 2)


class UpgradeTests(SandboxCase):
    def setUp(self):
        super().setUp()
        self.data = os.path.join(SANDBOX, "upgrade-data")
        shutil.rmtree(self.data, ignore_errors=True)
        self.plasmoids = os.path.join(self.data, "plasma", "plasmoids")
        os.makedirs(self.plasmoids)
        self.env = {"XDG_DATA_HOME": self.data}

    def upgrade(self):
        res = run("scripts/upgrade.sh", env=self.env)
        self.assertEqual(res.returncode, 0, res.stderr)

    def test_moves_the_renamed_top_bar_keys(self):
        # TopBarEdge, TopBarHeight, TopBarOpacity and PanelInOverview=TopBar became Panel names (decision 0038).
        for key, value in {"TopBarEdge": "Left", "TopBarHeight": "32", "TopBarOpacity": "Opaque"}.items():
            write_key(key, value)
        write_key("PanelInOverview", "TopBar")
        self.upgrade()
        self.upgrade()
        self.assertEqual(
            [read_key(k, default="gone") for k in ("PanelEdge", "PanelHeight", "PanelOpacity", "PanelInOverview")],
            ["Left", "32", "Opaque", "Panel"],
        )
        self.assertEqual([read_key(k, default="gone") for k in ("TopBarEdge", "TopBarHeight")], ["gone", "gone"])

    def test_a_value_saved_under_the_new_name_wins(self):
        write_key("TopBarEdge", "Left")
        write_key("PanelEdge", "Right")
        self.upgrade()
        self.assertEqual((read_key("PanelEdge"), read_key("TopBarEdge", default="gone")), ("Right", "gone"))

    def test_removes_settings_nothing_reads_and_keeps_the_rest(self):
        for key in ("DockOpacity", "ShowStripWithBoxes", "GridFolderDim", "GridPadding"):
            write_key(key, "7")
        self.upgrade()
        self.upgrade()
        self.assertEqual(
            [
                read_key(k, default="gone")
                for k in ("DockOpacity", "ShowStripWithBoxes", "GridFolderDim", "GridPadding")
            ],
            ["gone", "gone", "gone", "7"],
        )

    def test_removes_the_retired_settings_app_entry_only(self):
        apps = os.path.join(self.data, "applications")
        os.makedirs(apps)
        for name in ("vantage-tweaks.desktop", "other.desktop"):
            with open(os.path.join(apps, name), "w", encoding="utf-8") as fh:
                fh.write("[Desktop Entry]\n")
        self.upgrade()
        self.assertEqual(os.listdir(apps), ["other.desktop"])

    def test_moves_the_retired_layout_keys(self):
        write_key("Placement", "Left")
        self.upgrade()
        self.assertEqual((read_key("ThumbnailsPosition"), read_key("Placement", default="gone")), ("Left", "gone"))

    def test_drops_dangling_applet_links_and_refreshes_the_launcher(self):
        retired = os.path.join(self.plasmoids, "io.github.vazark.vantage.power")
        launcher = os.path.join(self.plasmoids, "io.github.vazark.vantage.launcher")
        os.symlink(os.path.join(SANDBOX, "no-such-dir"), retired)
        os.symlink(os.path.join(SANDBOX, "old-checkout"), launcher)
        self.upgrade()
        self.assertFalse(os.path.lexists(retired))
        self.assertEqual(os.path.realpath(launcher), os.path.join(ROOT, "plasmoid", "vantage-launcher"))

    def test_links_the_launcher_with_the_effect(self):
        self.upgrade()
        self.assertEqual(os.listdir(self.plasmoids), ["io.github.vazark.vantage.launcher"])


if __name__ == "__main__":
    unittest.main()
