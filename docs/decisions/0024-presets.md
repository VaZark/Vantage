# 0024: Presets for GNOME, GNOME 3.x and COSMIC

Status: accepted

The engine claims to express different desktops by settings alone, so `presets/gnome.conf`, `gnome2.conf` and `cosmic.conf` recreate three looks and `scripts/apply-preset.sh` applies them (only the keys named, previous values saved, `--group` to try one on a test settings group).
- gnome: GNOME 40+, strip on top, windows below the search bar, dash at the bottom, paged grid, grid fades down.
- gnome2: my reading of "gnome2" as GNOME 3.x before 40: vertical dash on the left, vertical thumbnail strip on the right, plain fade. If something else was meant (for example GNOME 2 panels), say so.
- cosmic: flat windows layout, scrolling grid, Cosmic transition, scale-up grid entrance.

Verified live on a test settings group: the three overviews and grids rendered clearly different (strip top / strip right with dash left / flat windows). Differences found: the Cosmic layout does not draw the workspace strip (`CosmicLayout` has none), so `Placement=Left` and the number labels have no effect there; COSMIC's own workspace bar is not reproduced. Search bars sit on top in all three (no key places the search bar on another edge yet). Both presets rely on the strip/dock edge keys only, which is the axis flexibility that exists today: strip (Placement), dock (DockEdge), top bar (top only).
