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
| EmptyWorkspaceOverview | true | Overview when last window closes |
| OneWindowPerApp | false | Focus-or-raise |

`Layout`, `Placement`, `ShowWorkspaces`, `WorkspaceBackground`, `MiniWindows`, `ShowSearch`, `Transition` and `TransitionMs` are read by the effect. The dock, Super-key, empty-workspace and focus-or-raise keys are read by other components or are still to be wired.

In the overview: click a workspace thumbnail to switch to it (click the current one to close), drop a window on a thumbnail to move it, mouse wheel or PageUp/PageDown change workspace, type to search, Esc clears the search then closes. See `docs/decisions/0004-reuse-kwin-windowheap.md`.

## Super key
Gnomify replaces Plasma's launcher on bare Super through KWin's own `[ModifierOnlyShortcuts]` hook, not a hack. See `docs/decisions/0002-super-key-via-modifier-only-shortcut.md`.

See `CLAUDE.md` for project traits and `docs/decisions/` for design calls.
