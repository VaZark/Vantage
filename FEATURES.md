# Features

One row per feature. Keep it in step with the code: see "Keeping FEATURES.md current" in `AGENTS.md`.

**GUI** = System Settings > Workspace Behavior > Desktop Effects > Vantage Overview (settings button), section named below; or the Vantage Launcher applet's Configure dialog (same sections). Script options: System Settings > KWin Scripts > Vantage Script.

| Feature | Options | GUI section |
|---|---|---|
| Overview layout (workspace orientation, a position per element, order and margins) | `WorkspaceOrientation`, `ThumbnailsPosition`, `SearchPosition`, `DotsPosition`, `OverviewStack` | Overview |
| Workspace backgrounds (boxes carousel) | `WorkspaceBoxes`, `WorkspaceBoxScaleAuto`, `WorkspaceBoxScale`, `WorkspaceBoxSpacing`, `MiniWindows` | Overview, Workspaces, Workspace thumbnails |
| Overview backdrop (wallpaper blur / flat colour / none) | `WorkspaceBackground`, `WorkspaceBackgroundTint` | Workspaces |
| Per-workspace wallpaper | `WorkspaceWallpapers`, `WorkspaceWallpaperSync` | KWin Scripts (the list `WorkspaceWallpapers` only in the config file) |
| Workspace strip / thumbnails | `ShowWorkspaces`, `WorkspaceThumbnail*` | Workspace thumbnails |
| Workspace dots | `ShowWorkspaceDots`, `WorkspaceDotsGap` | Workspace dots |
| Search | `ShowSearch`, `SearchMode`, `SearchIncludeWindows`, `SearchMaxResults` | Search |
| Application grid layout (pages / scroll, columns, rows, icon size, gaps, padding, label size) | `GridMode`, `GridOrientation`, `GridColumns*`, `GridRows*`, `GridMin*`, `GridIconSizeAuto`, `GridIconSize`, `GridRowGap*`, `GridColumnGap*`, `GridPadding`, `GridLabelSize`, `GridLabelGap`, `GridTilePadding`, `GridScaleBasis`, `GridSearchAlign` | Application grid |
| App grid backdrop (blur / solid colour) | `GridBackground`, `GridBackgroundTint` | Application grid |
| App grid paging (swipe distance, flick speed, markers, drag to another page) | `GridSwipeThreshold`, `GridFlickVelocity`, `GridPageMarkers`, `GridDragPageDelay`, `ScrollSpeed`, `ScrollNatural` | Application grid, Animation |
| App grid behaviour | `GridShowSearch`, `GridShowFavoritesFirst`, `GridHighlightAccent`, `GridHidePinned`, `GridShowWorkspaces`, `GridWorkspaceScale` | Application grid |
| App grid layout (order and margins from the top) | `GridStack` | Application grid |
| App folders (drag to make, rename; open in place of the grid, animated like the grid; hold a dragged icon to open a folder or go back) | `GridFolders`, `GridFoldersFile`, `GridDragFolderDelay`, `GridAnimation` | Application grid |
| Overview dock (favourites, running apps, menu button, look) | `ShowOverviewDock`, `ShowGridDock`, `DockEdge`, `DockSizeAuto`, `DockSize`, `MenuButton`, `ShowFavorites`, `DockFavoritesSource`, `DockPinsFile`, `DockOverflow`, `DockMaxIcons`, `OverviewDockShowRunning`, `DockThumbnail*`, `OverviewDock*`, `GridDock*` | Dock |
| Real Plasma dock panel | `DockEdge`, `DockSize`, `MenuButton`, `ShowFavorites` | Applet > Configure > "Reset and dock" |
| Panels in the overview / desktop panel look | `PanelInOverview`, `PanelBackgroundOpacity`, `PanelTransparencyCutoff`, `Overview*Panel*`, `Grid*Panel*`, `DesktopPanel*`, `PanelEdge`, `PanelHeight`, `PanelOpacity`, `DashOpacity` | Panels |
| Animations (overview, grid, workspace switch) | `Transition*`, `AppGridTransitionMs*`, `GridAnimation`, `WorkspaceSwitch*` | Animation |
| Launcher applet look: workspace indicator (default) or a classic launcher menu button | `Appearance` (applet setting, not in kwinrc) | Applet > Configure |
| Every overview setting, reset to defaults or a preset, and apply-dock, inside the applet's Configure dialog | all effect keys (same list as Desktop Effects > Vantage) | Applet > Configure > section pages, "Reset and dock" (panel picker for the dock) |
| Super key actions | `SuperTapAction`, `SuperDoubleAction`, `SuperInGridAction` | Keys |
| Swipe gestures (touchpad / touchscreen) | `GestureFingers`, `GestureCommitAt`, `GestureTouchscreen` | Keys |
| Dynamic workspaces, empty-workspace overview, one window per app | `DynamicWorkspaces`, `EmptyWorkspaceOverview`, `OneWindowPerApp` | KWin Scripts |
| Presets, including GNOME, Ubuntu, GNOME vertical, COSMIC, Plasma and elementary layouts | presets in `presets/*.conf` | Applet > Configure > "Reset and dock" |
| Reset to defaults (or to a preset) (`scripts/vantage-settings.sh reset [PRESET]`) | none | Applet > Configure > "Reset and dock" |
| Export / import all settings (`scripts/vantage-settings.sh export\|import FILE`) | none | none |
| Install / enable: effect, script and Launcher applet together (`scripts/install.sh [--enable\|--uninstall]`) | none | Desktop Effects toggle |
| Upgrade an older install: migrate saved settings, delete unused ones, refresh links (`scripts/upgrade.sh`) | none | none |
| Tests: unit, QML, nested KWin (`scripts/test.sh`); swipe gestures on a virtual touchpad in the live session (`scripts/test-gestures.sh`) | none | none |
| Check the live session for Meta and pill problems, including opening the overview once to prove Super works (`scripts/vantage-doctor.sh`, `--no-probe` skips that) | none | none |
