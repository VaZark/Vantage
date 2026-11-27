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

## Super key
Gnomify replaces Plasma's launcher on bare Super through KWin's own `[ModifierOnlyShortcuts]` hook, not a hack. See `docs/decisions/0002-super-key-via-modifier-only-shortcut.md`.

See `CLAUDE.md` for project traits and `docs/decisions/` for design calls.
