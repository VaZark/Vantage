# SPDX-License-Identifier: GPL-2.0-or-later
"""scripts/vantage-doctor.sh against canned KWin and plasmashell answers."""

import os
import unittest

from tests.unit.common import SANDBOX, SandboxCase, run

SHORTCUTS = "VantageOverview\nVantageOverviewOpen\nVantageGrid\nVantageGridOpen\nVantageLauncherActivate\n"
GOOD_WIDGETS = (
    "137 226 io.github.vazark.vantage.launcher\n"
    "137 189 org.kde.plasma.digitalclock\n"
    "137 212 org.kde.plasma.lock_logout\n"
)


class DoctorTests(SandboxCase):
    def doctor(self, **files):
        d = os.path.join(SANDBOX, "fixture")
        os.makedirs(d, exist_ok=True)
        base = {
            "enabled": "true",
            "loaded": "true",
            "shortcuts": SHORTCUTS,
            "widgets": GOOD_WIDGETS,
            "probe": "opens",
        }
        base.update(files)
        for name, text in base.items():
            with open(os.path.join(d, name), "w", encoding="utf-8") as fh:
                fh.write(text)
        return run("scripts/vantage-doctor.sh", env={"VANTAGE_DOCTOR_FIXTURE": d})

    def test_healthy_session_passes(self):
        res = self.doctor()
        self.assertEqual(res.returncode, 0, res.stdout)
        self.assertIn("all checks passed", res.stdout)

    def test_second_launcher_is_flagged_by_panel_and_widget(self):
        res = self.doctor(widgets=GOOD_WIDGETS + "137 229 org.kde.plasma.kickoff\n")
        self.assertEqual(res.returncode, 1)
        self.assertIn("another launcher", res.stdout)
        self.assertIn("panel 137 widget 229 (org.kde.plasma.kickoff)", res.stdout)

    def test_duplicate_listing_of_one_widget_is_reported_once(self):
        res = self.doctor(widgets=GOOD_WIDGETS + "137 229 org.kde.plasma.kickoff\n137 229 org.kde.plasma.kickoff\n")
        self.assertEqual(res.stdout.count("widget 229"), 1)

    def test_launcher_missing_from_panels(self):
        res = self.doctor(widgets="137 189 org.kde.plasma.digitalclock\n137 5 org.kde.plasma.kickoff\n")
        self.assertEqual(res.returncode, 1)
        self.assertIn("not on any panel", res.stdout)

    def test_effect_not_loaded(self):
        res = self.doctor(loaded="false")
        self.assertEqual(res.returncode, 1)
        self.assertIn("not loaded", res.stdout)

    def test_effect_not_enabled(self):
        res = self.doctor(enabled="false")
        self.assertEqual(res.returncode, 1)
        self.assertIn("not enabled", res.stdout)

    def test_missing_shortcut(self):
        res = self.doctor(shortcuts=SHORTCUTS.replace("VantageLauncherActivate\n", ""))
        self.assertEqual(res.returncode, 1)
        self.assertIn("VantageLauncherActivate is not registered", res.stdout)

    def test_healthy_session_proves_super_opens_the_effect(self):
        self.assertIn("PASS  Super opens the effect", self.doctor().stdout)

    def test_super_that_opens_nothing_fails_even_when_everything_is_installed(self):
        # The regression this check exists for: all pieces present, Super still dead.
        res = self.doctor(probe="silent")
        self.assertEqual(res.returncode, 1, res.stdout)
        self.assertIn("FAIL  Super does not open the effect", res.stdout)

    def test_open_overview_skips_the_super_check_without_failing(self):
        res = self.doctor(probe="busy")
        self.assertEqual(res.returncode, 0, res.stdout)
        self.assertIn("WARN  the overview is open, Super check skipped", res.stdout)

    def test_it_changes_nothing(self):
        before = sorted(os.listdir(SANDBOX))
        self.doctor()
        self.assertEqual(
            sorted(x for x in os.listdir(SANDBOX) if x != "fixture"), [x for x in before if x != "fixture"]
        )


if __name__ == "__main__":
    unittest.main()
