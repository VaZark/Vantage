# Gnomify

A configurable GNOME/COSMIC-style overview and flow engine for KDE Plasma 6 (KWin, Wayland). Status: the overview works with three layouts (Gnome, Cosmic, Side), search and transitions. Super-key handling and dock are separate branches.

## Install
```
scripts/install.sh
kwriteconfig6 --file kwinrc --group Plugins --key gnomifyEnabled true
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect gnomify
```
Toggle with `Meta+G` for now. Remove with `scripts/install.sh --uninstall`.

## Options
All options live in `effect/contents/config/main.xml` (group `Effect-gnomify` in `kwinrc`).

| Key | Default | Meaning |
|---|---|---|
| Layout | Gnome | Gnome (workspace strip + windows), Cosmic (flat, windows only), Side (vertical strip) |
| Placement | Top | Top, Bottom, Left, Right: strip edge (Gnome); Side uses Right, else Left; also the Slide origin |
| ShowWorkspaces | true | Workspace strip (Gnome, Side) |
| WorkspaceBackground | Wallpaper | Wallpaper, Flat or None: backdrop and workspace thumbnails |
| MiniWindows | 4 | Thumbnails per workspace; 0 hides |
| ShowSearch | true | Search bar and KRunner results |
| Transition | Zoom | Fade, Zoom, Slide, None |
| TransitionMs | 250 | Duration |
| DockEdge | Bottom | Dock edge (panel config) |
| DockSize | 48 | Dock icon size |
| MenuButton | true | Persistent menu button |
| ShowFavorites | true | Favorites in dock |
| SuperTapAction | Overview | First Super tap |
| SuperDoubleAction | Grid | Second Super tap |
| SuperTapWindowMs | 300 | Double-tap window for the Super helper |
| EmptyWorkspaceOverview | true | Overview when last window closes |
| OneWindowPerApp | false | Focus-or-raise |

`Layout`, `Placement`, `ShowWorkspaces`, `WorkspaceBackground`, `MiniWindows`, `ShowSearch`, `Transition` and `TransitionMs` are read by the effect. The dock, Super-key, empty-workspace and focus-or-raise keys are read by other components or are still to be wired.

In the overview: click a workspace thumbnail to switch to it (click the current one to close), drop a window on a thumbnail to move it, mouse wheel or PageUp/PageDown change workspace, type to search, Esc clears the search then closes. See `docs/decisions/0004-reuse-kwin-windowheap.md`.

## Dock
Gnomify does not draw a dock. The dock options configure your normal Plasma panel (see `docs/decisions/0005-dock-uses-native-panel.md`). Nothing changes until you run:
```
scripts/apply-dock.sh --dry-run             # show planned changes and the JS, change nothing
scripts/apply-dock.sh --inspect             # read-only: panels, widgets, launchers
scripts/apply-dock.sh --backup              # back up the panel config, then apply
scripts/apply-dock.sh --restore             # put the newest backup back (restarts plasmashell)
scripts/install.sh --apply-dock --dry-run   # same script via the installer
```
- **DockEdge** sets the panel location; **DockSize** sets thickness to `DockSize + 8` px.
- **MenuButton** false removes the launcher applet (kickoff, kicker, kickerdash or simplemenu); true re-adds it (at the end of the panel, same type as removed, else kickoff).
- **ShowFavorites** false empties the task manager's pinned launchers; true restores them. Originals are kept in `~/.local/state/gnomify/`.
- `--floating` / `--no-floating` set panel floating (there is no config key for it). Without them it is left alone.
- The target is the panel holding the Icons-only Task Manager, or `--panel ID`. Other panels are never touched.

Backups go to `~/.local/state/gnomify/plasma-org.kde.plasma.desktop-appletsrc.<timestamp>`. Status: `--dry-run` and `--inspect` are verified on a live Plasma session; the write path and `--restore` have not been run live. Use `--backup` the first time.

## KWin script
`script/` (id `gnomify-script`) is linked by `scripts/install.sh`. Enable it with:
```
kwriteconfig6 --file kwinrc --group Plugins --key gnomify-scriptEnabled true
qdbus6 org.kde.KWin /KWin reconfigure
```
A script can only read its own group, so `EmptyWorkspaceOverview` and `OneWindowPerApp` are mirrored in `[Script-gnomify-script]` of `kwinrc` (see `docs/decisions/0003-script-config-group.md`):
```
kwriteconfig6 --file kwinrc --group Script-gnomify-script --key OneWindowPerApp true
```
- **EmptyWorkspaceOverview** (default true): when the last normal window on the current desktop and output closes, calls `invokeShortcut GnomifyOverview`. The shortcut is a toggle, so closing the last window from inside an open overview closes it again.
- **OneWindowPerApp** (default false): when an app opens a new window and already has one (matched by desktop file name, else window class), the existing window is activated. The script cannot stop the app from creating the window and never closes it; the new window just ends up behind. Apps that set their identity late may not match.

## Super key
Gnomify can replace Plasma's launcher on bare Super through KWin's own `[ModifierOnlyShortcuts]` hook, not a hack. It is opt-in: the default install does not change Super. See `docs/decisions/0002-super-key-via-modifier-only-shortcut.md`.

```
scripts/install.sh --enable-super    # backs up the old Meta value, installs the helper, reconfigures KWin
scripts/install.sh --disable-super   # restores it (--uninstall does this too)
```

The helper (`helper/`, Python 3 with python-gobject) is a D-Bus service `org.gnomify.Helper` started on demand by D-Bus activation through a systemd user unit. A single Super tap runs `SuperTapAction` after a 300 ms wait; a second tap inside that window runs `SuperDoubleAction`. Values are read from `kwinrc` on each tap. `Overview` calls the `GnomifyOverview` shortcut; `Grid` and `None` open the Plasma launcher (no Gnomify grid exists yet). The 300 ms window is set with `--window-ms` or `GNOMIFY_SUPER_WINDOW_MS`, not a `kwinrc` key, because `effect/contents/config/main.xml` has no such key yet.

Cost of double-tap detection: a single tap is delayed by the window. Run tests with `python -m unittest discover helper/tests`.

Status: the timing logic is unit tested and the installer round trip is tested in a sandbox. Live behaviour on KWin 6.8 is not yet verified.

See `CLAUDE.md` for project traits and `docs/decisions/` for design calls.
