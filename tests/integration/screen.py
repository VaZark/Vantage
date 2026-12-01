#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Read a screenshot of the nested session.

screen.py kind FILE            prints "grid" when the middle of the screen is busy with icons, else "plain"
screen.py pixel FILE X Y       prints the colour at X,Y as #rrggbb
screen.py near FILE X Y HEX    exits 0 when the pixel is within 24 per channel of HEX
"""

import sys

from PIL import Image


def main(argv):
    mode, path = argv[0], argv[1]
    im = Image.open(path).convert("RGB")
    if mode == "kind":
        box = im.crop((200, 150, 1720, 850))
        colours = box.getcolors(maxcolors=1_000_000) or []
        print("grid" if len(colours) > 1500 else "plain")
    elif mode == "pixel":
        r, g, b = im.getpixel((int(argv[2]), int(argv[3])))
        print("#%02x%02x%02x" % (r, g, b))
    elif mode == "near":
        want = argv[4].lstrip("#")
        wr, wg, wb = (int(want[i : i + 2], 16) for i in (0, 2, 4))
        r, g, b = im.getpixel((int(argv[2]), int(argv[3])))
        return 0 if max(abs(r - wr), abs(g - wg), abs(b - wb)) <= 24 else 1
    else:
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
