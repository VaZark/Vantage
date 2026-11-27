# Gnomify

A configurable GNOME/COSMIC-style overview and flow engine for KDE Plasma 6 (KWin, Wayland). Status: skeleton; the placeholder overlay loads, real layouts are in progress.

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
| Layout | Gnome | Gnome, Cosmic or Side |
| Placement | Top | Top, Bottom, Left, Right |
| ShowWorkspaces | true | Workspace strip |
| WorkspaceBackground | Wallpaper | Wallpaper, Flat or None |
| MiniWindows | 4 | Thumbnails per workspace; 0 hides |
| ShowSearch | true | Search bar |
| Transition | Zoom | Fade, Zoom, Slide, None |
| TransitionMs | 250 | Duration |
| DockEdge | Bottom | Dock edge (panel config) |
| DockSize | 48 | Dock icon size |
| MenuButton | true | Persistent menu button |
| ShowFavorites | true | Favorites in dock |
| SuperTapAction | Overview | First Super tap |
| SuperDoubleAction | Grid | Second Super tap |
| EmptyWorkspaceOverview | true | Overview when last window closes |
| OneWindowPerApp | false | Focus-or-raise |

Only `Layout` and `TransitionMs` are read so far; the rest are defined and wired in later branches.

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
Gnomify replaces Plasma's launcher on bare Super through KWin's own `[ModifierOnlyShortcuts]` hook, not a hack. See `docs/decisions/0002-super-key-via-modifier-only-shortcut.md`.

See `CLAUDE.md` for project traits and `docs/decisions/` for design calls.
