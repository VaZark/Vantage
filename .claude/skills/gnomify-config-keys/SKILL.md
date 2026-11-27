---
name: gnomify-config-keys
description: Rules and the canonical list for Gnomify configuration keys (KConfigXT main.xml). Use when adding, renaming or documenting any option.
---

# Config key rules
- Single source of truth: `effect/contents/config/main.xml`. QML reads values via `effect.configuration.<key>` / `KWin.Effect` config.
- Group `Effect-gnomify` in `kwinrc`. Keys lowerCamelCase, enums as lowercase strings with `<choices>`.
- Every key needs a default, a `<label>`, and a row in the README option table. Add them in the same commit as the code.
- Renames need a migration note in `docs/decisions/`.

# Canonical keys (planned)
| Key | Type | Default | Meaning |
|---|---|---|---|
| layout | enum gnome/cosmic/side | gnome | Overview layout engine |
| placement | enum top/bottom/left/right | top | Where the workspace strip or window area sits |
| showWorkspaces | bool | true | Workspace strip on or off |
| workspaceBackground | enum wallpaper/flat/none | wallpaper | Workspace backdrop |
| miniWindows | int | 4 | Mini window thumbnails per workspace, 0 hides |
| showSearch | bool | true | Search bar on or off |
| transition | enum fade/zoom/slide/none | zoom | Transition effect |
| transitionMs | int | 250 | Transition duration |
| dockEdge | enum top/bottom/left/right | bottom | Dock edge (maps to panel config) |
| dockSize | int | 48 | Dock icon size |
| menuButton | bool | true | Persistent menu button |
| showFavorites | bool | true | Favorites in dock |
| superTapAction | enum overview/grid/none | overview | First Super tap |
| superDoubleAction | enum overview/grid/none | grid | Second Super tap |
| emptyWorkspaceOverview | bool | true | Open overview when the last window closes |
| oneWindowPerApp | bool | false | Focus-or-raise instead of new window |
