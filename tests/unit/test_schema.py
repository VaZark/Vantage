# SPDX-License-Identifier: GPL-2.0-or-later
"""The settings schema (effect/contents/config/main.xml) is complete and consistent."""

import json
import os
import re
import subprocess
import sys
import unittest

from tests.unit.common import ROOT, cfg

EFFECT = cfg.parse_schema()
SCRIPT = cfg.parse_schema(cfg.SCRIPT_SCHEMA)


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as fh:
        return fh.read()


class SchemaTests(unittest.TestCase):
    def test_keys_are_unique_upper_camel_case(self):
        keys = [e["key"] for e in EFFECT]
        self.assertEqual(len(keys), len(set(keys)), "duplicate keys")
        for k in keys:
            self.assertRegex(k, r"^[A-Z][A-Za-z0-9]*$", k)

    def test_every_key_has_label_and_valid_default(self):
        for e in EFFECT + SCRIPT:
            with self.subTest(key=e["key"]):
                self.assertNotEqual(e["label"], e["key"], "needs a <label>")
                if e["type"] in ("Bool", "Int", "Enum"):
                    self.assertNotEqual(e["default"], "", "needs a <default>")
                    cfg.validate(e, e["default"])
                if e["type"] == "Int":
                    self.assertLessEqual(e.get("min", -(2**31)), int(e["default"]))
                    self.assertLessEqual(int(e["default"]), e.get("max", 2**31 - 1))

    def test_enum_choices_are_upper_camel_case(self):
        for e in EFFECT:
            for c in e.get("choices", []):
                self.assertRegex(c, r"^[A-Z][A-Za-z0-9]*$", e["key"] + "." + c)

    def test_automatic_switch_has_its_number(self):
        keys = {e["key"] for e in EFFECT}
        for k in keys:
            if k.endswith("Auto") and k[:-4] + "" in keys:
                continue
            if k.endswith("Auto"):
                self.assertIn(k[:-4], keys, k + " has no matching value key")

    def test_every_key_is_in_the_reference(self):
        text = read("docs/reference.md")
        for e in EFFECT + SCRIPT:
            if e["key"] in cfg.HIDDEN_KEYS or e["key"] == "WorkspaceWallpaperOriginal":
                continue
            with self.subTest(key=e["key"]):
                self.assertTrue(re.search(r"\| %s \|" % re.escape(e["key"]), text), "missing from docs/reference.md")

    def test_every_key_is_in_a_settings_section(self):
        groups = cfg.load_groups()
        listed = {k for name, v in groups.items() if isinstance(v, list) for k in v if not k.startswith("#")}
        for e in EFFECT + SCRIPT:
            with self.subTest(key=e["key"]):
                self.assertIn(e["key"], listed, "missing from settings/groups.json")

    def test_groups_name_only_existing_keys(self):
        known = {e["key"] for e in EFFECT + SCRIPT}
        groups = json.loads(read("settings/groups.json"))
        for name, items in groups.items():
            if isinstance(items, list):
                for k in items:
                    if not k.startswith("#"):
                        self.assertIn(k, known, "%s lists unknown key %s" % (name, k))

    def test_settings_pages_have_a_widget_per_key(self):
        effect_ui = read("effect/contents/ui/config.ui")
        script_ui = read("script/contents/ui/config.ui")
        skip = cfg.HIDDEN_KEYS
        script_keys = {e["key"] for e in SCRIPT}
        for e in EFFECT:
            k = e["key"]
            if k in skip or e["type"] == "StringList" or k in script_keys:
                continue
            with self.subTest(key=k):
                self.assertIn('name="kcfg_%s"' % k, effect_ui, "regenerate: scripts/gen-config-ui.py")
        for e in SCRIPT:
            if e["type"] != "StringList" and e["key"] not in skip:
                with self.subTest(key=e["key"]):
                    self.assertIn('name="kcfg_%s"' % e["key"], script_ui)

    def test_settings_pages_are_up_to_date(self):
        """config.ui equals what scripts/gen-config-ui.py makes from the schema now."""
        paths = ["effect/contents/ui/config.ui", "script/contents/ui/config.ui"]
        before = {p: read(p) for p in paths}
        try:
            res = subprocess.run([sys.executable, "scripts/gen-config-ui.py"], capture_output=True, text=True, cwd=ROOT)
            self.assertEqual(res.returncode, 0, res.stderr)
            for p in paths:
                self.assertEqual(read(p), before[p], p + " is stale: run scripts/gen-config-ui.py")
        finally:
            for p, text in before.items():
                with open(os.path.join(ROOT, p), "w", encoding="utf-8") as fh:
                    fh.write(text)

    def test_enums_in_constants_js_match_the_schema(self):
        text = read("effect/contents/ui/constants.js")
        by_key = {e["key"]: e for e in EFFECT if e["type"] == "Enum"}
        found = 0
        for name, body in re.findall(r"^const (\w+) = \{([^}]*)\};", text, re.M):
            if name not in by_key:
                continue
            found += 1
            pairs = re.findall(r"(\w+):\s*(\d+)", body)
            self.assertEqual(
                [p[0] for p in sorted(pairs, key=lambda p: int(p[1]))],
                by_key[name]["choices"],
                "constants.js %s differs from main.xml order" % name,
            )
            self.assertEqual([int(p[1]) for p in pairs], list(range(len(pairs))), name + " indices")
        self.assertGreater(found, 10, "constants.js not parsed")

    def test_every_config_key_used_in_qml_exists(self):
        known = {e["key"] for e in EFFECT}
        used = set()
        for base, _dirs, files in os.walk(os.path.join(ROOT, "effect/contents/ui")):
            for f in files:
                if f.endswith((".qml", ".js")):
                    with open(os.path.join(base, f), encoding="utf-8") as fh:
                        used |= set(re.findall(r"configuration\.([A-Z][A-Za-z0-9]*)", fh.read()))
        self.assertEqual(sorted(used - known), [], "QML reads keys that main.xml does not define")


if __name__ == "__main__":
    unittest.main()
