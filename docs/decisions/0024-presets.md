# 0024: Presets

Status: accepted

The engine claims to express different overview styles by settings alone, so `presets/*.conf` recreate four looks and `scripts/apply-preset.sh` applies them (only the keys named, previous values saved, `--group` to try one on a test settings group). Presets are named for what they look like, not after other projects:
- `workspace-boxes`: the default. Workspaces as boxes with wallpaper and windows in a carousel, floating search, dash at the bottom, paged grid that fades in downwards.
- `strip-and-windows`: a thumbnail strip along the top, the current workspace's windows below the search bar, dash at the bottom.
- `side-dash-and-strip`: a vertical dash on the left and a vertical thumbnail strip on the right, windows in the middle, plain fades.
- `flat-windows`: flat windows-only overview with a small numbered strip on the left, scrolling app library, scale-up grid entrance.

Note: the enum values of `Layout` (Gnome, Cosmic, Side) and `Transition` (Gnome, Cosmic, ...) still carry other projects' names; renaming them would touch saved settings, so it is a separate decision.

Verified live earlier on a test settings group (when the presets still had other names): the three overviews and grids rendered clearly different. The Cosmic layout does not draw the workspace strip, so `Placement` and number labels have no effect there.
