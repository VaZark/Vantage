# SPDX-License-Identifier: GPL-2.0-or-later
"""Shared setup for the unit tests: a private kwinrc and state dir, so nothing touches the real session.

Import this module first: vantage_config reads VANTAGE_KWINRC when it is imported.
"""

import os
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(__file__))))
SANDBOX = tempfile.mkdtemp(prefix="vantage-test-")
RC = os.path.join(SANDBOX, "kwinrc")
os.environ["VANTAGE_KWINRC"] = RC
os.environ["XDG_STATE_HOME"] = os.path.join(SANDBOX, "state")
os.environ["XDG_CONFIG_HOME"] = os.path.join(SANDBOX, "config")
sys.path.insert(0, os.path.join(ROOT, "settings"))

import vantage_config as cfg  # noqa: E402


def cleanup():
    shutil.rmtree(SANDBOX, ignore_errors=True)


def read_key(key, group=cfg.EFFECT_GROUP, default=""):
    out = subprocess.run(
        ["kreadconfig6", "--file", RC, "--group", group, "--key", key, "--default", default],
        capture_output=True,
        text=True,
        check=True,
    )
    return out.stdout.strip()


def write_key(key, value, group=cfg.EFFECT_GROUP):
    subprocess.run(["kwriteconfig6", "--file", RC, "--group", group, "--key", key, "--", value], check=True)


def run(*cmd, **kw):
    env = {**os.environ, **kw.pop("env", {})}
    return subprocess.run(cmd, capture_output=True, text=True, env=env, cwd=ROOT, **kw)


class SandboxCase(unittest.TestCase):
    """Starts every test with an empty kwinrc and state dir."""

    def setUp(self):
        for path in (RC, os.environ["XDG_STATE_HOME"], os.environ["XDG_CONFIG_HOME"]):
            if os.path.isdir(path):
                shutil.rmtree(path)
            elif os.path.exists(path):
                os.remove(path)
