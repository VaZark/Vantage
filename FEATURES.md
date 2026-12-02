# Features

One row per feature. Keep it in step with the code: see "Keeping FEATURES.md current" in `AGENTS.md`.

**GUI** = System Settings > Workspace Behavior > Desktop Effects > Vantage Overview (settings button), section named below; or the Vantage Launcher applet's Configure dialog (same sections). Script options: System Settings > KWin Scripts > Vantage Script.

| Feature | Options | GUI section |
|---|---|---|
| Overview layout (boxes carousel, strip, side) | `Layout`, `WorkspaceBoxes`, `WorkspaceBoxScale`, `WorkspaceBoxSpacing`, `MiniWindows` | Overview |
| Overview backdrop (wallpaper blur / flat colour / none) | `WorkspaceBackground`, `WorkspaceBackgroundTint` | Overview |
| Per-workspace wallpaper | `WorkspaceWallpapers`, `WorkspaceWallpaperSync` | KWin Scripts (the list `WorkspaceWallpapers` only in the config file) |
| Workspace strip / thumbnails | `ShowWorkspaces`, `ShowStripWithBoxes`, `Placement`, `WorkspaceThumbnail*` | Workspace thumbnails |
| Workspace dots | `ShowWorkspaceDots` | Workspace thumbnails |
| Search | `ShowSearch`, `SearchPlacement`, `SearchMode`, `SearchIncludeWindows`, `SearchMaxResults` | Search |
| Application grid layout (pages / scroll, columns, rows, icon size, gaps, padding, label size) | `GridMode`, `GridOrientation`, `GridColumns*`, `GridRows*`, `GridMin*`, `GridIconSize`, `GridRowGap*`, `GridColumnGap*`, `GridPadding`, `GridLabelSize`, `GridLabelGap`, `GridTilePadding`, `GridScaleBasis`, `GridSearchAlign` | Application grid |
| App grid backdrop (blur / solid colour) | `GridBackground`, `GridBackgroundTint` | Application grid |
| App grid paging (swipe distance, flick speed, markers) | `GridSwipeThreshold`, `GridFlickVelocity`, `GridPageMarkers`, `ScrollSpeed`, `ScrollNatural` | Application grid, Animation |
| App grid behaviour | `GridShowFavoritesFirst`, `GridHighlightAccent`, `GridHidePinned`, `GridShowWorkspaces`, `GridWorkspace*` | Application grid |
| App folders (drag to make, rename, popup size/look) | `GridFolders`, `GridFoldersFile`, `GridFolderWidth`, `GridFolderColumns`, `GridFolderDim`, `GridFolderOpacity` | Application grid |
| Overview dock (favourites, running apps, menu button, look) | `ShowOverviewDock`, `ShowGridDock`, `DockEdge`, `DockSize`, `MenuButton`, `ShowFavorites`, `DockFavoritesSource`, `DockPinsFile`, `DockOverflow`, `DockMaxIcons`, `OverviewDockShowRunning`, `DockThumbnail*`, `OverviewDock*`, `GridDock*` | Dock |
| Real Plasma dock panel | `DockEdge`, `DockSize`, `MenuButton`, `ShowFavorites` | Applet > Configure > "Reset and dock" |
| Panels in the overview / desktop panel look | `PanelInOverview`, `PanelBackgroundOpacity`, `PanelTransparencyCutoff`, `Overview*Panel*`, `Grid*Panel*`, `DesktopPanel*`, `PanelEdge`, `PanelHeight`, `PanelOpacity`, `DashOpacity` | Panels |
| Animations (overview, grid, workspace switch) | `Transition*`, `AppGridTransitionMs*`, `GridAnimation`, `WorkspaceSwitch*` | Animation |
| Launcher applet look: workspace indicator (default) or a classic launcher menu button | `Appearance` (applet setting, not in kwinrc) | Applet > Configure |
| Every overview setting, reset to defaults or a preset, and apply-dock, inside the applet's Configure dialog | all effect keys (same list as Desktop Effects > Vantage) | Applet > Configure > section pages, "Reset and dock" (panel picker for the dock) |
| Super key actions | `SuperTapAction`, `SuperDoubleAction`, `SuperInGridAction` | Keys |
| Swipe gestures (touchpad / touchscreen) | `GestureFingers`, `GestureTouchscreen` | Keys |
| Dynamic workspaces, empty-workspace overview, one window per app | `DynamicWorkspaces`, `EmptyWorkspaceOverview`, `OneWindowPerApp` | KWin Scripts |
| Presets | presets in `presets/*.conf` | Applet > Configure > "Reset and dock" |
| Reset to defaults (or to a preset) (`scripts/vantage-settings.sh reset [PRESET]`) | none | Applet > Configure > "Reset and dock" |
| Export / import all settings (`scripts/vantage-settings.sh export\|import FILE`) | none | none |
| Install / enable (`scripts/install.sh [--enable\|--uninstall]`) | none | Desktop Effects toggle |
| Tests: unit, QML, nested KWin (`scripts/test.sh`) | none | none |
| Check the live session for Meta and pill problems, including opening the overview once to prove Super works (`scripts/vantage-doctor.sh`, `--no-probe` skips that) | none | none |
