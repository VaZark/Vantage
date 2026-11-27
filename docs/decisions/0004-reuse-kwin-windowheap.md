# 0004: Reuse KWin's WindowHeap for the window grid; Milou for search

Status: accepted

Numbered 0004 because `0003-script-config-group.md` already exists on main.

## Context
The overview needs a window grid (layout, hover, drag, close, keyboard nav). Writing one duplicates KWin's work (trait 1).

## Decision
- Import `org.kde.kwin.private.effects` and use `WindowHeap` / `WindowHeapDelegate` as is. They are installed as plain QML plus a plugin (`/usr/lib/qt6/qml/org/kde/kwin/private/effects`), and load fine from a third-party effect. The "private" module has no stability promise, so a KWin update may break it; the fallback is a small hand-written grid.
- `WindowHeap` looks up names from the host scope: `effect.partialActivationFactor`, `effect.gestureInProgress`, `effect.animationDuration` (ours), `targetScreen`, and the `itemDragged/DroppedOutOfScreen` signals. `SceneEffect` already has the signals and `checkItem*OutOfScreen()`; `main.qml` adds the two properties, and `ScreenView.qml` defines `targetScreen`.
- `partialActivationFactor` is animated 0 to 1 for the Zoom transition, so the heap itself flies windows from their real place into the grid. Other transitions keep it at 1.
- Search: `org.kde.milou` (`ResultsView`) is importable and is used for non-window results; window filtering uses `WindowFilterModel.filter` (title/app match).
- Layouts are separate files in `effect/contents/ui/layouts/`, chosen by `Layout`.

## Limits and not done
- Window drag between outputs is left to `SceneEffect`'s built-in handling; not tested (single output here).
- No gesture support (`gestureInProgress` is always false).
- Workspace thumbnails are plain wallpaper plus scaled window thumbnails, not live desktop renders.

## Testing note
KWin keeps QML components cached per URL for the life of the process, so reloading an effect after editing its files can silently run the old code. A dev copy under another effect id (`gnomifydev`, with `contents/` symlinked to the worktree) gives a fresh URL and always loads the new code.

Update: typing now opens a dedicated search view by default, see `0017-search-view.md`. The window filter above remains as `SearchMode` Windows.
