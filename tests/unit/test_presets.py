# SPDX-License-Identifier: GPL-2.0-or-later
"""Every preset only names real keys with valid values."""

import glob
import os
import unittest

from tests.unit.common import ROOT, cfg

SCHEMA = {e["key"]: e for e in cfg.parse_schema()}
FILES = sorted(glob.glob(os.path.join(ROOT, "presets", "*.conf")))


class PresetTests(unittest.TestCase):
    def test_there_are_presets(self):
        self.assertGreaterEqual(len(FILES), 5)

    def test_keys_and_values(self):
        for path in FILES:
            name = os.path.basename(path)
            with open(path, encoding="utf-8") as fh:
                lines = fh.read().splitlines()
            for line in lines:
                if not line.strip() or line.startswith("#"):
                    continue
                with self.subTest(preset=name, line=line):
                    key, _, value = line.partition("=")
                    self.assertIn(key, SCHEMA, "unknown key")
                    if value:
                        cfg.validate(SCHEMA[key], value)

    def test_shots_header(self):
        for path in FILES:
            with open(path, encoding="utf-8") as fh:
                first = fh.readline().strip()
            with self.subTest(preset=os.path.basename(path)):
                self.assertRegex(first, r"^# shots: (overview|grid|both|none)$")

    def test_defaults_preset_is_not_stale(self):
        """defaults.conf lists every key the schema knows (it is the `Reset` baseline)."""
        path = os.path.join(ROOT, "presets", "defaults.conf")
        if not os.path.exists(path):
            self.skipTest("no defaults preset")
        with open(path, encoding="utf-8") as fh:
            named = {ln.partition("=")[0] for ln in fh if "=" in ln and not ln.startswith("#")}
        skip = cfg.HIDDEN_KEYS | {"WorkspaceWallpaperOriginal"}
        missing = sorted(k for k in SCHEMA if k not in named and k not in skip)
        self.assertEqual(missing, [], "refresh with scripts/dump-config.py --defaults")


if __name__ == "__main__":
    unittest.main()
