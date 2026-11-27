# 0026 Right-click menu and hiding pinned apps

Right-clicking an app in the application grid (also inside an open folder) or an icon in the dock opens a small menu: **Open** (**New window** for a running app in the dock) and **Pin to favourites** / **Unpin from favourites**. Pinning uses Plasma's own favourites store (`KAStatsFavoritesModel.addFavorite` / `removeFavorite`), the same one the dock and the launcher read, so a pin shows in the dock at once and in the launcher too. The menu is a `QQC2.Menu` with `popupType: Popup.Item`: it is drawn inside the effect's window, because a separate popup window cannot appear above a KWin effect. One `AppContextMenu.qml` serves both places; the cell and the dock only tell it which app and where.

`GridHidePinned` (default off) leaves dock-pinned apps out of the grid. It only counts while the grid really shows the dock with its favourites (`ShowGridDock` and `ShowFavorites`), never for search results (a search must find every app), and an app inside a folder is unaffected by it.

Known gap: a favourite that is the default browser (`preferred://browser`) is not matched against the app list, so it stays in the grid when `GridHidePinned` is on.

Not done: pinning folders, and a menu entry for the app's own actions (jump-list tasks).
