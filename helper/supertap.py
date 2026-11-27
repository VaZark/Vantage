"""Tap / double-tap state machine for the Gnomify Super-key helper.

Pure logic, no D-Bus and no GLib, so it can be unit tested. The service
(gnomify-helper.py) injects a real timer and real action runners.
SPDX-License-Identifier: GPL-2.0-or-later
"""

OVERVIEW = "Overview"
GRID = "Grid"
NONE = "None"
ACTIONS = (OVERVIEW, GRID, NONE)

DEFAULT_TAP = OVERVIEW
DEFAULT_DOUBLE = GRID
DEFAULT_WINDOW_MS = 300


def normalize(value, default):
    """Map a kwinrc string to a canonical action name (case-insensitive)."""
    for action in ACTIONS:
        if (value or "").strip().lower() == action.lower():
            return action
    return default


class SuperTap:
    """Call `pressed()` once per bare Super release.

    One release starts a window of `window_ms`; if it expires, the tap action
    runs. A second release inside the window runs the double action instead.
    `schedule(ms, callback)` returns a handle, `cancel(handle)` stops it, and
    `run(action)` performs an action. `config()` returns (tap, double, window_ms)
    and is read at the start of each sequence so kwinrc edits apply live.
    """

    def __init__(self, schedule, cancel, run, config):
        self._schedule = schedule
        self._cancel = cancel
        self._run = run
        self._config = config
        self._handle = None
        self._double = DEFAULT_DOUBLE

    @property
    def waiting(self):
        return self._handle is not None

    def pressed(self):
        if self._handle is not None:
            self._cancel(self._handle)
            self._handle = None
            self._run(self._double)
            return
        tap, double, window_ms = self._config()
        self._double = double
        self._handle = self._schedule(window_ms, lambda: self._expired(tap))

    def _expired(self, tap):
        self._handle = None
        self._run(tap)
