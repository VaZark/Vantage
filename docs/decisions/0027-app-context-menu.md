# 0027 Right-click menu and hiding pinned apps

Status: accepted

Right-clicking an app in the application grid (also inside an open folder) or an icon in the dock opens a small menu: **Open** (**New window** for a running app in the dock) and **Pin to favourites** / **Unpin from favourites**. Pinning uses Plasma's own favourites store (`KAStatsFavoritesModel.addFavorite` / `removeFavorite`), the same one the dock and the launcher read, so a pin shows in the dock at once and in the launcher too. The menu is a `QQC2.Menu` with `popupType: Popup.Item`: it is drawn inside the effect's window, because a separate popup window cannot appear above a KWin effect. One `AppContextMenu.qml` serves both places; the cell and the dock only tell it which app and where.

`GridHidePinned` (default off) leaves dock-pinned apps out of the grid. It only counts while the grid really shows the dock with its favourites (`ShowGridDock` and `ShowFavorites`), never for search results (a search must find every app), and an app inside a folder is unaffected by it.

Drag and drop: dragging an app from the grid onto the dock pins it (the dock outlines itself while a drag is over it); dragging a pinned icon out of the dock and dropping it anywhere outside unpins it. The grid already had its own drag ghost (`FolderLayer`, key `vantage-app`) for folders; the dock's `DropArea` reads the dragged entry from that ghost and marks the drop as claimed, so an app dragged out of a folder onto the dock is pinned and not also taken out of the folder. The keyboard way to the menu is the Menu key in the grid (menu below the search field).

Hiding and ordering: `GridHidePinned` is on by default. The order of the grid is always the user's own, with no setting: dragging an icon onto the outer quarter of another icon places it before or after it (a marker shows where); the middle still makes or fills a folder, and folders themselves can be moved. The order is the list of keys (`app:<id>`, `folder:<id>`) saved as `"order"` in the folders file next to the folders. Icons that have no place yet (nothing dragged, new apps) keep the default order: favourites first if `GridShowFavoritesFirst` is on, then A-Z, after the placed ones; so a fresh install is alphabetical. Search results are always A-Z. The dock keeps Plasma's order of the favourites: dropping a pinned icon at another slot of the dock moves it there (`favoritesModel.moveRow`).

Folders follow the same rule: the apps inside a folder are A-Z until one is dragged within the open folder (before or after another one); then the folder keeps its own order (`"custom": true` in the folders file). Folders exist only in the application grid, not in the dock or the search results.

Dropping on empty space (under the tiles, past the last icon) puts the icon last, in the grid and in an open folder; a drop on the dock beyond the last pinned slot lands on the last pinned slot. A drop in the thin gap between two tiles counts as empty space too.

An open folder pages and scrolls like its parent grid: it feeds its icons to the same `PagedGrid` / `ScrollGrid` the main grid uses (through a small host object in `FolderLayer`), so Pages or Scroll, Horizontal or Vertical, the dots, the page keys, the scrollbar and drag and drop inside the folder are shared, not copied. The panel shows at most three rows of three.

The folder box measures the room first: the content area (inside the panels and the dock) minus a margin. It then picks the number of rows (at most three, fewer if the icons need fewer or the room is short) and, if even one row does not fit, scales the cells and icons down; the box is centred in that area, not on the whole screen. The page hints (side chevrons) of the main grid are not shown in a folder, as in GNOME's folder dialog: only the page dots, which sit inside the box.

Known gap: a favourite that is the default browser (`preferred://browser`) is not matched against the app list, so it stays in the grid when `GridHidePinned` is on.

Not done: pinning folders, and a menu entry for the app's own actions (jump-list tasks).
