# 0024: Presets

Status: accepted

The engine claims to express different overview styles by settings alone, so `presets/*.conf` recreate four looks and `scripts/apply-preset.sh` applies them (only the keys named, previous values saved, `--group` to try one on a test settings group). Presets are named for what they look like, not after other projects:
- `workspace-boxes`: the default. Workspaces as boxes with wallpaper and windows in a carousel, floating search, dash at the bottom, paged grid that fades in downwards.
- `strip-and-windows`: a thumbnail strip along the top, the current workspace's windows below the search bar, dash at the bottom.
- `side-dash-and-strip`: a vertical dash on the left and a vertical thumbnail strip on the right, windows in the middle, plain fades.
- `flat-windows`: flat windows-only overview with a small numbered strip on the left, scrolling app library, scale-up grid entrance.

Note: the enum values of `Layout` (Gnome, Cosmic, Side) and `Transition` (Gnome, Cosmic, ...) still carry other projects' names; renaming them would touch saved settings, so it is a separate decision.

Verified live earlier on a test settings group (when the presets still had other names): the three overviews and grids rendered clearly different. The Cosmic layout does not draw the workspace strip, so `Placement` and number labels have no effect there.

## Screenshots and stored settings (2026-11-27)
- `scripts/shoot.sh` renders the effect in a throwaway nested KWin with its own D-Bus session and config (dark Breeze colours, an explicit wallpaper per workspace, dummy Konsole and Dolphin windows), so no real window or text can end up in the repo. `screenshots/presets/` holds every preset's overview and grid; `screenshots/changes/` holds before/after pairs (see `screenshots/README.md`). First attempt lessons: negative values need `kwriteconfig6 ... -- -1`, a preset that resets the wallpaper key blanks the nested wallpaper (so the harness sets it again after each preset), and the first aborted run once left a stray Dolphin window in the real session (closed).
- Every setting is stored: `presets/defaults.conf` lists all schema defaults (`scripts/dump-config.py --defaults`), and `scripts/dump-config.py --current --save` writes the full current settings to `~/.local/state/gnomify/config-*.conf` (a snapshot was saved); both are valid `apply-preset.sh --file` inputs.
## Click on a window in the overview
Not reproduced: with probes in the effect, clicking either of two windows in the current box (Wayland Firefox and Dolphin, Konsole, and an X11 test window) activated the clicked window and closed the overview. Needs the exact situation from the user.
