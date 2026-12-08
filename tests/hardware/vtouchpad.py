#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Plays swipes on a virtual multitouch touchpad created through /dev/uinput.

libinput treats the device like a real touchpad and turns the finger movement into swipe
gestures, so KWin's gesture code runs for real. Needs write access to /dev/uinput (group `input`).

Usage: vtouchpad.py FINGERS STEP...
  STEP is up, down, left, right (a long swipe), the same with a distance in device units
  ("up:150", 10 units = 1 mm; a bare direction is 500), the same followed by ":hold" to keep the
  fingers down for 3 seconds before lifting them (a swipe stopped half way), or pause.
"""

import fcntl
import os
import struct
import sys
import time

EV_SYN, EV_KEY, EV_ABS = 0x00, 0x01, 0x03
BTN_LEFT, BTN_TOUCH = 0x110, 0x14A
TOOL_BUTTONS = {1: 0x145, 2: 0x14D, 3: 0x14E, 4: 0x14F}  # BTN_TOOL_FINGER .. BTN_TOOL_QUADTAP
ABS_X, ABS_Y, ABS_MT_SLOT, ABS_MT_TRACKING_ID, ABS_MT_X, ABS_MT_Y = 0x00, 0x01, 0x2F, 0x39, 0x35, 0x36
WIDTH, HEIGHT = 1000, 700  # device units; with the resolution below this is a 100 x 70 mm pad

UI_DEV_CREATE, UI_DEV_DESTROY = 0x5501, 0x5502


def _ui_ioctl(number: int) -> int:
    """_IOW('U', number, int): the request code of the UI_SET_* ioctls."""
    return (1 << 30) | (4 << 16) | (ord("U") << 8) | number


UI_SET_EVBIT, UI_SET_KEYBIT, UI_SET_ABSBIT, UI_SET_PROPBIT = (_ui_ioctl(n) for n in (100, 101, 103, 110))
INPUT_PROP_POINTER = 0

# A bare direction is a long swipe, well past KWin's threshold; "up:60" is a short one.
DIRECTIONS = {"up": (0, -1), "down": (0, 1), "left": (-1, 0), "right": (1, 0)}


def parse_step(step: str) -> tuple[int, int, bool] | None:
    """(dx, dy, hold) for "up", "up:150", "up:150:hold" and so on; None for anything else."""
    direction, _, rest = step.partition(":")
    distance, _, hold = rest.partition(":")
    if direction not in DIRECTIONS or (distance and not distance.isdigit()) or hold not in ("", "hold"):
        return None
    length = int(distance) if distance else 500
    return DIRECTIONS[direction][0] * length, DIRECTIONS[direction][1] * length, hold == "hold"


class Touchpad:
    def __init__(self) -> None:
        self.fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
        for ev in (EV_KEY, EV_ABS, EV_SYN):
            fcntl.ioctl(self.fd, UI_SET_EVBIT, ev)
        for key in (BTN_LEFT, BTN_TOUCH, *TOOL_BUTTONS.values()):
            fcntl.ioctl(self.fd, UI_SET_KEYBIT, key)
        for axis in (ABS_X, ABS_Y, ABS_MT_SLOT, ABS_MT_TRACKING_ID, ABS_MT_X, ABS_MT_Y):
            fcntl.ioctl(self.fd, UI_SET_ABSBIT, axis)
        fcntl.ioctl(self.fd, UI_SET_PROPBIT, INPUT_PROP_POINTER)
        # struct uinput_user_dev: name, id, ff_effects_max, then absmax/absmin/absfuzz/absflat[64].
        absmax, absmin = [0] * 64, [0] * 64
        absmax[ABS_X] = absmax[ABS_MT_X] = WIDTH
        absmax[ABS_Y] = absmax[ABS_MT_Y] = HEIGHT
        absmax[ABS_MT_SLOT] = 4
        absmax[ABS_MT_TRACKING_ID] = 65535
        header = struct.pack("80sHHHHI", b"Vantage test touchpad", 3, 0x1234, 0x5678, 1, 0)
        os.write(self.fd, header + struct.pack("64i", *absmax) + struct.pack("64i", *absmin) + bytes(512))
        fcntl.ioctl(self.fd, UI_DEV_CREATE)
        time.sleep(1.5)  # let libinput and KWin pick the device up

    def close(self) -> None:
        time.sleep(0.5)
        fcntl.ioctl(self.fd, UI_DEV_DESTROY)
        os.close(self.fd)

    def _event(self, kind: int, code: int, value: int) -> None:
        os.write(self.fd, struct.pack("llHHi", 0, 0, kind, code, value))

    def _move(self, fingers: int, x: int, y: int) -> None:
        for slot in range(fingers):
            self._event(EV_ABS, ABS_MT_SLOT, slot)
            self._event(EV_ABS, ABS_MT_X, x + slot * 80)
            self._event(EV_ABS, ABS_MT_Y, y)
        self._event(EV_ABS, ABS_X, x)
        self._event(EV_ABS, ABS_Y, y)
        self._event(EV_SYN, 0, 0)

    def swipe(self, fingers: int, dx: int, dy: int, hold: bool = False, steps: int = 25) -> None:
        x0, y0 = WIDTH // 2 - dx // 2, HEIGHT // 2 - dy // 2
        for slot in range(fingers):
            self._event(EV_ABS, ABS_MT_SLOT, slot)
            self._event(EV_ABS, ABS_MT_TRACKING_ID, 100 + slot)
        self._event(EV_KEY, BTN_TOUCH, 1)
        self._event(EV_KEY, TOOL_BUTTONS[fingers], 1)
        self._move(fingers, x0, y0)
        time.sleep(0.15)  # libinput waits for the fingers to settle before it calls it a swipe
        for i in range(1, steps + 1):
            self._move(fingers, x0 + dx * i // steps, y0 + dy * i // steps)
            time.sleep(0.012)
        if hold:
            time.sleep(3)
        for slot in range(fingers):
            self._event(EV_ABS, ABS_MT_SLOT, slot)
            self._event(EV_ABS, ABS_MT_TRACKING_ID, -1)
        self._event(EV_KEY, BTN_TOUCH, 0)
        self._event(EV_KEY, TOOL_BUTTONS[fingers], 0)
        self._event(EV_SYN, 0, 0)


def main(argv: list[str]) -> int:
    if len(argv) < 3 or not argv[1].isdigit() or not 1 <= int(argv[1]) <= 4:
        print(__doc__, file=sys.stderr)
        return 2
    fingers, steps = int(argv[1]), argv[2:]
    unknown = [s for s in steps if s != "pause" and parse_step(s) is None]
    if unknown:
        print(f"unknown step: {unknown[0]}", file=sys.stderr)
        return 2
    pad = Touchpad()
    try:
        for step in steps:
            if step == "pause":
                time.sleep(1.5)
            else:
                pad.swipe(fingers, *parse_step(step))
                time.sleep(0.8)  # lets the effect finish its animation before the next swipe
    finally:
        pad.close()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
