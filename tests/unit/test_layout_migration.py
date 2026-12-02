# SPDX-License-Identifier: GPL-2.0-or-later
"""Retired edge settings become an axis and an ordered stack without losing the arrangement."""

import os
import unittest

from tests.unit.common import SANDBOX, SandboxCase, cfg, read_key, run, write_key


def order(new, key="OverviewStack"):
    return [entry.split(":")[0] for entry in new[key].split(",")]


class ReleasedKeyTests(unittest.TestCase):
    def test_the_default_arrangement_stays_automatic(self):
        new = cfg.layout_migration({"Layout": "Gnome", "Placement": "Top", "SearchPlacement": "Top"})
        self.assertEqual(
            new,
            {"WorkspaceOrientation": "Horizontal", "ThumbnailsPosition": "Auto", "DotsPosition": "Auto", "SearchPosition": "Top"},
        )

    def test_every_edge_is_kept_even_across_each_other(self):
        for edge in ("Bottom", "Left", "Right"):
            new = cfg.layout_migration({"Placement": edge, "SearchPlacement": "Bottom"})
            self.assertEqual((new["ThumbnailsPosition"], new["DotsPosition"], new["SearchPosition"]), (edge, edge, "Bottom"))

    def test_the_side_layout_keeps_horizontal_workspaces(self):
        new = cfg.layout_migration({"Layout": "Side", "Placement": "Top"})
        self.assertEqual((new["WorkspaceOrientation"], new["ThumbnailsPosition"]), ("Horizontal", "Left"))

    def test_cosmic_turns_strip_and_boxes_off_and_keeps_the_dots_edge(self):
        new = cfg.layout_migration({"Layout": "Cosmic", "Placement": "Left"})
        self.assertEqual((new["ShowWorkspaces"], new["WorkspaceBoxes"], new["DotsPosition"]), ("false", "false", "Left"))

    def test_a_search_edge_alone_touches_nothing_else(self):
        self.assertEqual(cfg.layout_migration({"SearchPlacement": "Right"}), {"SearchPosition": "Right"})

    def test_grid_thumbnails_above_the_search_field(self):
        new = cfg.layout_migration({"GridWorkspacesPlacement": "AboveSearch"})
        self.assertEqual(order(new, "GridStack"), ["Thumbnails", "Search", "Apps"])
        self.assertNotIn("OverviewStack", new)

    def test_every_value_is_valid_in_the_schema(self):
        schema = {e["key"]: e for e in cfg.parse_schema()}
        edges = ("Top", "Bottom", "Left", "Right")
        cases = [cfg.layout_migration({"Placement": e, "SearchPlacement": s}) for e in edges for s in edges]
        cases += [cfg.layout_migration({"OverviewAxis": a}, "Workspaces,Search,Thumbnails,Dots") for a in ("Vertical", "Horizontal")]
        for new in cases:
            for key, value in new.items():
                cfg.validate(schema[key], value)


class OneAxisTests(unittest.TestCase):
    """The unreleased settings that listed the workspaces as an element on one axis."""

    def test_a_horizontal_axis_is_vertical_workspaces(self):
        new = cfg.layout_migration({"OverviewAxis": "Horizontal"}, "Search:0:0,Thumbnails:0:0,Workspaces:0:0,Dots:0:0")
        self.assertEqual(
            new,
            {
                "WorkspaceOrientation": "Vertical",
                "ThumbnailsPosition": "Auto",
                "SearchPosition": "Left",
                "DotsPosition": "Right",
                "OverviewStack": "Search:0:0,Thumbnails:0:0,Dots:0:0",
            },
        )

    def test_elements_after_the_workspaces_are_listed_from_outside_in_with_margins_turned(self):
        new = cfg.layout_migration({}, "Workspaces:0:0,Dots:1:2,Search:3:4,Thumbnails:5:6")
        self.assertEqual(new["OverviewStack"], "Thumbnails:6:5,Search:4:3,Dots:2:1")
        self.assertEqual((new["ThumbnailsPosition"], new["SearchPosition"]), ("Bottom", "Bottom"))


class StackTests(unittest.TestCase):
    def test_any_text_parses_to_every_element_once(self):
        got = cfg.parse_stack("Search:4:8,Search:1:1,Nope:2:2,Dots:x:-3", cfg.STACKS["OverviewStack"])
        self.assertEqual(got, [("Thumbnails", 0, 0), ("Search", 4, 8), ("Dots", 0, 0)])

    def test_a_missing_element_takes_its_default_side(self):
        got = cfg.parse_stack("Search,Dots", cfg.STACKS["OverviewStack"])
        self.assertEqual([e[0] for e in got], ["Thumbnails", "Search", "Dots"])

    def test_schema_and_preset_defaults_are_complete(self):
        for e in cfg.parse_schema():
            if e["key"] in cfg.STACKS:
                parsed = cfg.parse_stack(e["default"], cfg.STACKS[e["key"]])
                self.assertEqual(cfg.format_stack(parsed), e["default"])


class OptionalElementTests(unittest.TestCase):
    # The workspaces are what the overview is for, the applications what the application grid is for:
    # closing either is the off switch.
    CORE = {("GridStack", "Apps")}
    TOGGLES = {
        ("OverviewStack", "Thumbnails"): "ShowWorkspaces",
        ("OverviewStack", "Search"): "ShowSearch",
        ("OverviewStack", "Dots"): "ShowWorkspaceDots",
        ("GridStack", "Search"): "GridShowSearch",
        ("GridStack", "Thumbnails"): "GridShowWorkspaces",
    }

    def test_every_element_of_a_stack_can_be_switched_off(self):
        schema = {e["key"]: e for e in cfg.parse_schema()}
        elements = {(key, name) for key, names in cfg.STACKS.items() for name in names}
        self.assertEqual(elements - self.CORE, set(self.TOGGLES))
        for key in self.TOGGLES.values():
            self.assertEqual(schema[key]["type"], "Bool", key)

    def test_the_grid_entrance_can_be_switched_off(self):
        self.assertIn("None", next(e for e in cfg.parse_schema() if e["key"] == "GridAnimation")["choices"])


class RestoreTests(SandboxCase):
    def test_a_backup_from_before_the_change_still_restores_the_arrangement(self):
        backup = os.path.join(SANDBOX, "old-backup.conf")
        with open(backup, "w", encoding="utf-8") as fh:
            fh.write("Placement=Left\n")
        res = run("scripts/apply-preset.sh", "--file", backup)
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(read_key("ThumbnailsPosition"), "Left")
        self.assertEqual(read_key("Placement", default="gone"), "gone")


class UpgradeMigrationTests(SandboxCase):
    def migrate(self):
        res = run("python3", "settings/vantage_config.py", "migrate-layout")
        self.assertEqual(res.returncode, 0, res.stderr)

    def test_runs_once_and_removes_the_old_keys(self):
        write_key("Placement", "Left")
        self.migrate()
        self.assertEqual(read_key("ThumbnailsPosition"), "Left")
        self.assertEqual(read_key("Placement", default="gone"), "gone")
        write_key("ThumbnailsPosition", "Right")
        self.migrate()
        self.assertEqual(read_key("ThumbnailsPosition"), "Right")

    def test_a_one_axis_stack_without_its_axis_key_is_converted_once(self):
        write_key("OverviewStack", "Workspaces:0:0,Search:0:0")
        self.migrate()
        self.migrate()
        self.assertEqual((read_key("SearchPosition"), read_key("OverviewStack")), ("Bottom", "Thumbnails:0:0,Search:0:0,Dots:0:0"))


