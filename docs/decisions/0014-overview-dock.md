# 0014: The overview has its own dock

Status: accepted

## Context
Requirement: the dock made for the overview is shown in the overview and the desktop panel is not (GNOME's dash). KWin cannot tell which dock window is "the overview one", so mirroring panels (0013, `Overlay`) cannot do it. The overview dock is therefore drawn inside the effect, from Plasma's own models (trait 1). The desktop panel keeps `PanelInOverview=Hidden` as default; `DockMirror` and `Overlay` are unchanged.

## Decision
- `OverviewDock.qml`, loaded by `ScreenView.qml` when `ShowOverviewDock` (new, default true). A translucent rounded plate fitted to its content, centred on `DockEdge`, icons of size `DockSize`, fading and sliding in with `effect.progress`.
- Content: pinned apps, then running apps not already pinned, then the menu button (`MenuButton`), which calls `effect.openGrid()`. `OverviewDockShowRunning` (new, default true) hides running apps. `ShowFavorites` hides the pinned ones.
- Space: `ScreenView` puts a margin of `dock.reserve` on the layout loader and the grid loader on the dock's edge. Layouts and `AppGrid` are untouched, which keeps the diff small for branches that edit them.
- Click on a running app: unminimize, switch to its desktop if needed, make it the active window, close the overview. Click on a pinned app that is not running: launch it. Middle click: launch a new instance. Launching uses the Kicker model's `trigger()`, as `AppGrid` does.

## Data sources
- Running apps: KWin's `WindowModel`, normal windows, grouped by `desktopFileName` (else `resourceClass`). `org.kde.taskmanager` `TasksModel` exists on this machine, but it is a Wayland client of the compositor and KWin would be connecting to itself; I did not try it in-process (a deadlock would hang the session). The window model is already inside KWin and needs no protocol.
- Pinned apps, in order of preference: (1) Kicker's `KAStatsFavoritesModel` if it has rows (what "Add to Favorites" in the launcher fills; also used by the grid's favourites-first). On this machine it is empty (0007). (2) The `launchers=` line of the user's panel (icontasks), read once and read-only with `grep` through Plasma5Support's `executable` engine, since an effect cannot read other config groups. Entries are resolved to name, icon and launcher through the Kicker `AppsModel`; `preferred://` entries (default browser) are skipped. This is the list the user's panel shows, which is what exists here.
- Menu button: always opens Gnomify's own app grid, not the Plasma launcher applet.

## Limits
- The icontasks list comes from the first `launchers=` line in the appletsrc; with several task managers (for instance a second dock made by `apply-dock.sh --create-dock`, which copies the list) the first one wins. A change in the panel shows up after the effect is reloaded (the list is read when the dock is created).
- Running-app matching is by desktop file name; apps whose window class differs from their desktop id show as a separate, non-pinned icon.
- Dock sits on every output.
- The desktop panel combo: `scripts/apply-dock.sh --hide-original` or `--autohide` hides the desktop panel; it does not affect the overview dock.

## Favourites source (2026-11-27)
The dock read the task manager's pinned launchers from the panel config file, which breaks when that panel is replaced or plasmashell has not written it yet (the file had no `launchers=` line after the old panel was removed), and it skipped `preferred://browser`. Now: `DockFavorites` (own list, in order) first; if empty, Plasma's favourites; then the launchers asked from plasmashell (evaluateScript) with the config file as a fallback. `preferred://browser` resolves through `xdg-settings get default-web-browser`. The user's list was set once from their old panel: Firefox (default browser), Zed, Bitwig, Todo. Verified live: the dock shows those four plus the running Konsole. Note: the Plasma dash panel created earlier (id 161) was no longer there when I checked; I did not remove it.

## Favourites: Plasma's own store, stable client id; tiny thumbnails
Avoiding a list of our own: `main.qml` calls `initForClient("org.kde.gnomify.favorites")` on the stock `KAStatsFavoritesModel`, so the dock reads and writes Plasma's favourites store (KActivities stats), the one launchers use, under a stable id instead of a panel-instance id. It is not tied to any panel, so removing a panel cannot lose it. Without `initForClient` the model is empty (the earlier `addFavorite` probes did nothing). Found 6 favourites there (Bitwig, Firefox, DBeaver, Steam, Dolphin, Drawy). I added Zed and Todo (the pinned apps of the user's old panel) through `addFavorite`, which makes 8; remove them with `removeFavorite` or from a launcher if unwanted. `DockFavorites` (an own list) was dropped again.
`DockThumbnails` / `DockThumbnailSize`: a tiny live `WindowThumbnail` (KWin's own item) of each running app's window on the side of its dock icon, off by default, for checking the dock against the windows. Verified live: Firefox and Konsole thumbnails above their icons.
## Top panel on close
Verified on a 5 s close: the panel's widgets stay at full strength while its background colour converges smoothly to the real panel's (35,36,41 vs 33,36,40 on the desktop) instead of popping in.
