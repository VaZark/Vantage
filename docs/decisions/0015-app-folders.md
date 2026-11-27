# 0015: Application folders in the grid

Status: accepted

## Context
The user asked for GNOME-style folders in the application grid, in both Scroll and Pages mode. Folders need to survive restarts, and a KWin QML effect has no file API.

## Persistence: what an effect can do
Checked on Plasma 6.8.3:
- `effect.configuration` (KConfigXT) is read-only from QML.
- `org.kde.config` only exports `KAuthorized` and `KWindowStateSaver`; there is no writable config type.
- `XMLHttpRequest` PUT to `file://` is off unless `QML_XHR_ALLOW_FILE_WRITE=1` is set in the kwin_wayland environment, which the effect cannot do.
- The effect cannot call `tweaks/gnomify_config.py` (no process API in QML, no D-Bus helper).
- `org.kde.plasma.plasma5support` with the `executable` data engine is installed (`plasma_engine_executable.so`) and loads inside the effect. It runs a shell command and returns stdout.

## Decision
- `FolderStore.qml` (one instance in `main.qml`, shared by all outputs) keeps the folders and persists them with the `executable` engine: `cat` to read, `echo <base64> | base64 -d > file.tmp && mv` to write (atomic, UTF-8 safe).
- File: `~/.config/gnomify/app-folders.json` (honours `XDG_CONFIG_HOME`), overridable with the `GridFoldersFile` key (used for tests).
- Format: `{"folders":[{"id","name","apps":["org.kde.dolphin.desktop", ...]}]}`. Apps are keyed by desktop file id (Kicker's `favoriteId`, `applications:` prefix stripped, compared case-insensitively). Order of `apps` is the order shown in the folder (new apps are appended).
- Top-level order is not stored: items sort as before (favorites first, then A-Z), with folders sorted by name among the apps. Dragging to reorder is not implemented.
- Keys: `GridFolders` (default true) turns the feature off; `GridFoldersFile`.
- Default is no folders; a `GridDefaultFolders` preset was not added.

Verified: write, UTF-8 name round trip and reload under a fresh effect id.

## Behaviour
- Folder tile = rounded tile with up to 4 (2x2) or 9 (3x3) member icons, plus the name. Members are hidden from the top level.
- Click or Enter opens a centred popup over a dimmed backdrop; the title is an editable field. Esc closes the popup first (a second Esc closes the grid), a click outside closes it. Arrows move inside it, Enter launches.
- Drag app onto app = new folder named "Folder" (rename in the popup); onto a folder = add; out of the popup = remove. A folder left with fewer than two apps dissolves.
- Search is flat: apps inside folders are found and shown normally, no folder tiles.
- Apps listed in a folder but no longer installed stay in the file and are ignored on screen.

## Limits
- The `executable` engine runs `sh`. The only dynamic parts are the path (single-quoted) and base64 text, so nothing user-typed reaches the shell unescaped. It depends on Plasma's plasma5support, which is a private-ish API like the Kicker models (0007).
- Writes are asynchronous and last-writer-wins; two outputs share one store so they do not race each other, but a manual edit of the file is only picked up after the effect reloads.
- Mouse drag and drop was driven by an offscreen test harness with real pointer events in both modes, not live: the live ydotool pointer did not land where requested. Live checks done: effect loads, folder tile and popup render, Enter opens, Esc closes the folder before the grid.
- No auto-scroll or page flip while dragging near an edge; a folder tile cannot itself be dragged, so folders are not reorderable or nestable.
- Pointer handlers also see presses through the popup backdrop, so cells under an open popup disable their handlers (`AppCell.covered`). Taps on cells are stamped (`cellTapStamp`) so the grid's "tap empty space closes" handler ignores them.
