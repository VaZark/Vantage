# 0021: GNOME grid defaults, gaps and tap claiming

Status: accepted

## Decisions
- Defaults follow GNOME: Pages mode, 96 px icons (shrinking to fit), 7 columns, 5 rows (one more of each than GNOME at the user's request).
- Tiles keep a fixed size (icon + label); leftover space is a gap. `GridRowGap` / `GridColumnGap` set a fixed gap, 0 spreads the free space. Padding is never grown to create spacing.
- Folder tile is always a 3x3 preview. The open folder is GNOME's dialog: three columns, up to three rows before it scrolls, big editable title with a pencil on hover.
- Bug: a click on a folder, a page dot or a workspace tile closed the overview. `TapHandler` only takes a passive grab, so the backdrop's tap handler also fired. Interactive items now call `effect.claimTap()` on press and the backdrop and grid ignore claimed gestures.

## Verified live (real pointer clicks)
Page dot changes page, folder click opens the dialog, title click focuses the field with a cursor. Typing a new name was not tested live (no keystrokes into the session); the rename path is unchanged.

## Folder backdrop: blur the top layer, do not dim twice
Before, an open folder put a 55% black rectangle over the whole screen, on top of the backdrop that already carries a 70% theme-colour tint, so the background was darkened twice. Blur my Shell (README) does it the other way round: the overview uses a static blur of the wallpaper, and the app-folder background uses a dynamic blur of what is under it. Here the backdrop stays blurred and tinted once (ScreenView); an open folder blurs only the app tiles (`ShaderEffectSource` + `FastBlur` in FolderLayer, sharp tiles hidden meanwhile) with no extra black. Measured live: backdrop pixels are identical with the folder closed and open.
Not verified: V-Shell's own implementation (not read). The backdrop blur is still a live `FastBlur`, not a cached image.

## Auto-fit grid (replaces the fixed 7 x 5 default)
Like CSS `auto-fit` with a minimum track count: the icon size is fixed (`GridIconSize`), columns and rows are whatever fits (`GridColumns` / `GridRows` 0 = auto, >0 = pinned), never below `GridMinColumns` x `GridMinRows` (4 x 3 on the horizontal axis, swapped to 3 x 4 on the vertical one). If the minimum does not fit at the chosen icon size, the icon shrinks. Free space is still shared as gaps. Visually the default is unchanged on a 1080p screen (7 x 5); verified live that icon size 128 gives 5 x 3 and 56 gives about 11 x 6.

## Dock per mode
`ShowOverviewDock` / `ShowGridDock` hide the overview dock in the overview or in the app grid. Look per mode: `OverviewDock*` and `GridDock*` for Opacity, BorderWidth, BorderOpacity and Tint (colour; empty = theme background). The dock reads the set for the mode that is open (`effect.gridMode`) and switches when you press Super again. The earlier unprefixed `DockOpacity`, `DockBorderWidth`, `DockBorderOpacity` were renamed (a day old, nobody has saved values worth migrating). Verified live: grid dock tinted with a border, and hidden with `ShowGridDock=false`; overview-mode keys share the code path and were not separately screenshotted.

## Page markers
`PageMarker.qml`: GNOME-style edge hints (soft strip + chevron) on the side where a previous / next page exists, clickable, in the side margins (horizontal pages) or along the top/bottom edge (vertical pages). `GridPageMarkers` turns them off. Size follows `screenScale`. Verified live: right marker on page 1, none on the left; changing `GridIconSize` reflows the grid live (96 -> 64 gave 10 x 6) and the markers keep their place. Clicking a marker and the vertical orientation were not tested live.

## Icon size vs GNOME and COSMIC; folder keyboard focus
Read from source: GNOME Shell `iconGrid.js` has `ICON_SIZE = 96` and picks the largest of 96/64/48/32/24/16 that fits the page; the 2020 SCSS fixed the tile at 118 px with a 64 px icon (an older default; GNOME's own issue tracker says to be conservative about going past 64 to 96). COSMIC's app library lays apps out 7 per row (`chunks(7)` in `cosmic-applibrary/src/app.rs`); its icon size was not found in the source I fetched, so not verified. The 120 px I had saved was past GNOME's maximum of 96, so it is removed and the default stays 96 at 96 dpi.
While a folder is open it owns the keyboard (`FolderLayer` focus scope: arrows, PageUp/Down, Home/End, Enter, Esc, F2 to rename); on close focus returns to the search field. Before, arrows moved the grid underneath because the search field kept focus. Verified live with real keys: Down + Right moved inside the folder, the base grid selection stayed, Esc closed the folder and put the cursor back in the search field.

## Menu button toggle, translucent folder
The dock's menu button is a toggle like GNOME's Show Apps: from the overview it opens the grid, from the grid it returns to the overview,. With `ShowGridDock=false` there is no button and nothing breaks (the dock loader is inactive and its reserve is 0); verified live: grid opens, Super/toggle closes it, no QML errors in the journal.
Open folder: the blurred tiles are darkened only lightly (`GridFolderDim`, 12 %) and the panel is see-through (`GridFolderOpacity`, 48 %), instead of a near-black panel. V-Shell's schema (fetched) has no folder dim or opacity option (only folder icon size, columns, rows, spacing, centering and remove/close buttons), so these values are my own choice, not copied from it. Folder columns/rows/icon size are a possible follow-up.

## Close: no flash of black
Measured by sampling frames of a slowed close (2.4 s): the screen went to pure black (mean 0, 100 % black) for two frames, then snapped to the desktop. Cause: the fading backdrop uncovered the effect's empty surface (the real desktop is only drawn once the effect hides), and closing from the grid had no windows to show. Fixes: a plain `WorkspaceWallpaper` is always painted under the fading backdrop, and `deactivate()` leaves the grid first (`gridMode = false` while still activated), so the grid cross-fades into the overview and the windows zoom back home. After: no black frames, the wallpaper stays under the fade. A short cut remains at the very end, when the effect hides and the real desktop (panel, live windows) is drawn again; the panel was not mirrored in the effect.

## Windows: same logic as KWin's Window View
Read `src/plugins/windowview/Main.qml`, `windowvieweffect.cpp` and `overview/Main.qml` (KDE/kwin on GitHub). They (1) flip `organized` on open and off on close and let the `WindowHeap` itself animate every window between its real place and its slot (`animationDuration = effect.animationDuration`), (2) give each delegate `partialActivationFactor: organized ? 1 : 0` with a Behavior, and (3) parent the thumbnails to a full-screen item (`contentItemParent: container`), so real window positions are screen coordinates. `deactivate()` calls the QML `stop()` and only hides the effect after the animation time (shutdown timer).
Ours drove the zoom from the overview's progress and corrected the heap's origin with a translation, which is what made windows start too centred and then jump into place. `WindowGrid` now uses the KWin approach (custom `WindowHeapDelegate`, `contentItemParent` = scene root, no origin shift; middle-click and down-swipe close are included as in KWin). Verified live with a slowed transition: windows fly from their real places into the boxes and back out to the exact real geometry on close; closing from the grid shows the windows already in place under the fading grid, no black frame. Not verified at normal speed, with several monitors, or the Side layout; in the Cosmic layout a faint "No results" text was visible behind the windows once (stale search state after a live reconfigure; not investigated).

## Panel fades back in on close
With `PanelInOverview = Hidden` the real panel used to appear only when the effect hid, a last small flash. KWin's Window View draws the dock windows as thumbnails that fade with the overview; `ScreenView` now does the same for Hidden: the panel mirror is drawn only while the overview opens or closes and fades with `1 - progress` (Overlay still keeps it at full strength). Verified live on a slowed close: the panel is already at full strength before the effect hides.
