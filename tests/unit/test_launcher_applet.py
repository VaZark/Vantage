# SPDX-License-Identifier: GPL-2.0-or-later
"""The Vantage Launcher applet: its Appearance option, schema, settings page and docs stay in step."""

import os
import re
import unittest
import xml.etree.ElementTree as ET

from tests.unit.common import ROOT

APPLET = os.path.join(ROOT, "plasmoid", "vantage-launcher", "contents")
NS = {"k": "http://www.kde.org/standards/kcfg/1.0"}


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as fh:
        return fh.read()


def entry(name):
    tree = ET.parse(os.path.join(APPLET, "config", "main.xml"))
    found = tree.getroot().findall(f".//k:entry[@name='{name}']", NS)
    return found[0] if found else None


class AppearanceOptionTests(unittest.TestCase):
    def test_default_is_the_workspace_indicator(self):
        e = entry("Appearance")
        self.assertIsNotNone(e, "Appearance is missing from the applet's main.xml")
        self.assertEqual(e.get("type"), "Enum")
        self.assertEqual(e.find("k:default", NS).text, "Indicator")

    def test_choices_are_the_indicator_then_the_button(self):
        # main.qml reads the index (0 Indicator, 1 Button), so the order is part of the contract.
        names = [c.get("name") for c in entry("Appearance").findall("k:choices/k:choice", NS)]
        self.assertEqual(names, ["Indicator", "Button"])

    def test_applet_reads_the_option_with_the_button_as_index_one(self):
        self.assertRegex(
            read("plasmoid/vantage-launcher/contents/ui/main.qml"), r"Plasmoid\.configuration\.Appearance === 1"
        )

    def test_settings_page_binds_the_option_and_lists_both_looks(self):
        page = read("plasmoid/vantage-launcher/contents/ui/configGeneral.qml")
        self.assertIn("cfg_Appearance: appearance.currentIndex", page)
        self.assertEqual(len(re.findall(r"i18n\(\"(?:Workspace indicator|Launcher menu button)\"\)", page)), 2)

    def test_button_runs_the_same_launcher_flow_as_the_key(self):
        # The button must go through the Super flow, not open the overview directly.
        qml = read("plasmoid/vantage-launcher/contents/ui/main.qml")
        self.assertRegex(qml, r"id: buttonArea[\s\S]*?onClicked: root\.activateVantage\(\)")

    def test_hover_enlarges_only_the_hovered_dot_without_moving_the_others(self):
        # Growing width/height reflows the layout, so the neighbours and the pill shift. The hover
        # must be a visual scale instead. Both copies of the indicator are checked: keep them alike.
        for path in ("plasmoid/vantage-launcher/contents/ui/main.qml", "effect/contents/ui/WorkspaceDots.qml"):
            with self.subTest(file=path):
                qml = read(path)
                self.assertRegex(qml, r"\n\s+scale: grow\n")
                self.assertNotRegex(qml, r"(width|height):[^\n]*\* grow")

    def test_documented_in_reference_and_features(self):
        self.assertIn("Appearance", read("docs", "reference.md"))
        self.assertIn("Appearance", read("FEATURES.md"))


if __name__ == "__main__":
    unittest.main()
