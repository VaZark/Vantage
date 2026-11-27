"""Unit tests for the Super tap state machine. Run: python -m unittest discover helper/tests"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import supertap  # noqa: E402


class FakeClock:
    """Deterministic timer: advance(ms) fires due callbacks in order."""

    def __init__(self):
        self.now = 0
        self.timers = {}
        self.next_id = 1

    def schedule(self, ms, cb):
        handle = self.next_id
        self.next_id += 1
        self.timers[handle] = (self.now + ms, cb)
        return handle

    def cancel(self, handle):
        del self.timers[handle]

    def advance(self, ms):
        end = self.now + ms
        while True:
            due = sorted((t, h) for h, (t, _) in self.timers.items() if t <= end)
            if not due:
                break
            t, h = due[0]
            self.now = t
            _, cb = self.timers.pop(h)
            cb()
        self.now = end


class SuperTapTest(unittest.TestCase):
    def make(self, tap="Overview", double="Grid", window=300):
        self.clock = FakeClock()
        self.ran = []
        self.cfg = [tap, double, window]
        self.st = supertap.SuperTap(self.clock.schedule, self.clock.cancel,
                                    self.ran.append, lambda: tuple(self.cfg))

    def test_single_tap_fires_after_window(self):
        self.make()
        self.st.pressed()
        self.clock.advance(299)
        self.assertEqual(self.ran, [])
        self.clock.advance(1)
        self.assertEqual(self.ran, ["Overview"])
        self.assertFalse(self.st.waiting)

    def test_double_tap_fires_only_double(self):
        self.make()
        self.st.pressed()
        self.clock.advance(150)
        self.st.pressed()
        self.clock.advance(1000)
        self.assertEqual(self.ran, ["Grid"])

    def test_second_tap_after_window_is_new_single(self):
        self.make()
        self.st.pressed()
        self.clock.advance(400)
        self.st.pressed()
        self.clock.advance(400)
        self.assertEqual(self.ran, ["Overview", "Overview"])

    def test_triple_tap_is_double_then_single(self):
        self.make()
        for _ in range(3):
            self.st.pressed()
            self.clock.advance(50)
        self.clock.advance(400)
        self.assertEqual(self.ran, ["Grid", "Overview"])

    def test_config_read_per_sequence(self):
        self.make()
        self.st.pressed()
        self.cfg[:] = ["Grid", "Overview", 300]  # mid-sequence change: ignored
        self.clock.advance(300)
        self.assertEqual(self.ran, ["Overview"])
        self.st.pressed()  # new sequence picks up the new config
        self.clock.advance(100)
        self.st.pressed()
        self.assertEqual(self.ran, ["Overview", "Overview"])

    def test_custom_window(self):
        self.make(window=100)
        self.st.pressed()
        self.clock.advance(100)
        self.assertEqual(self.ran, ["Overview"])

    def test_normalize(self):
        self.assertEqual(supertap.normalize("overview", "x"), "Overview")
        self.assertEqual(supertap.normalize(" GRID ", "x"), "Grid")
        self.assertEqual(supertap.normalize("none", "x"), "None")
        self.assertEqual(supertap.normalize("", "Grid"), "Grid")
        self.assertEqual(supertap.normalize("bogus", "Overview"), "Overview")


if __name__ == "__main__":
    unittest.main()
