---
name: vantage-config-keys
description: Rules and the canonical list for Vantage configuration keys (KConfigXT main.xml). Use when adding, renaming or documenting any option.
---

# Config key rules
- Single source of truth: `effect/contents/config/main.xml`. QML reads values via `effect.configuration.<key>` / `KWin.Effect` config.
- Group `Effect-vantage` in `kwinrc`. Keys UpperCamelCase (KWin convention, as in the Cube effect), enum choices UpperCamelCase in `<choices>`.
- Every key needs a default, a `<label>`, and a row in the option table of docs/reference.md. Add them in the same commit as the code.
- Also update the row in `FEATURES.md` (feature, options, GUI section) in the same commit.
- Renames need a migration note in `docs/decisions/`.

# Canonical keys (planned)
| Key | Type | Default | Meaning |
|---|---|---|---|
| WorkspaceOrientation | enum Horizontal/Vertical | Horizontal | Direction the workspaces run |
| ThumbnailsPosition | enum Auto/Top/Bottom/Left/Right | Auto | Edge of the thumbnail strip |
| SearchPosition | enum Top/Bottom/Left/Right | Top | Edge of the search bar |
| DotsPosition | enum Auto/Top/Bottom/Left/Right | Auto | Edge of the workspace dots |
| OverviewStack | string | Thumbnails:0:0,Search:0:0,Dots:0:0 | Outermost first, `Name:edge margin:centre margin` |
| ShowWorkspaces | bool | true | Workspace strip on or off |
| ShowWorkspaceDots | bool | false | Workspace dots indicator (pill = current) |
| GridShowSearch | bool | true | App grid search field on or off |
| WorkspaceDotsGap | int 0-200 | 18 | Space around the dots, px |
| WorkspaceBackground | enum wallpaper/flat/none | wallpaper | Workspace backdrop |
| WorkspaceWallpapers | stringlist | empty | Image per workspace (entry N = workspace N+1, empty = Plasma wallpaper) |
| WorkspaceWallpaperSync | bool | false | Apply the workspace wallpaper to the real desktop on switch (script) |
| MiniWindows | int | 4 | Window previews per strip thumbnail, 0 hides |
| WorkspaceThumbnailScaleAuto | bool | true | Choose the thumbnail size automatically (13 percent of the screen, or 6 percent next to the workspace boxes) |
| WorkspaceThumbnailScale | int 0-40 | 8 | Workspace thumbnail size, percent of the screen's shorter side (0 hides the strip) |
| WorkspaceThumbnailLabels | enum None/Number/Name | None | Label on strip thumbnails |
| WorkspaceThumbnailCloseButton | bool | false | Hover x removing an empty workspace (never the last) |
| WorkspaceThumbnailSpacing | int 0-64 | 8 | Gap between strip thumbnails (px) |
| WorkspaceThumbnailRadius | int 0-48 | 5 | Strip thumbnail corner radius (px) |
| WorkspaceBoxes | bool | true | Gnome/Side: workspaces as boxes with wallpaper and windows (carousel) |
| WorkspaceBoxScale | int 50-100 | 80 | Current box size, percent of the window area |
| WorkspaceBoxSpacing | int 0-200 | 24 | Gap between boxes in px |
| ShowSearch | bool | true | Search bar on or off |
| PanelEdge | enum Auto/Top/Bottom/Left/Right | Auto | Edge of the persisting panel (Auto: the only panel, else Top) |
| SearchMode | enum View/Windows | View | Search view or window-grid filter only |
| SearchIncludeWindows | bool | true | Windows group in the search view |
| SearchMaxResults | int 5-50 | 20 | Max results in the search view |
| GridColumnsAuto | bool | true | Fit as many columns as the icon size allows |
| GridColumns | int 2-16 | 7 | Columns in the application grid |
| GridMode | enum scroll/pages | pages | Grid: continuous scroll or snapping pages |
| GridOrientation | enum Auto/Vertical/Horizontal | Auto | Grid direction for both modes |
| ScrollSpeed | int 25-400 | 100 | Wheel/touchpad speed percent (grid, search, folders) |
| ScrollNatural | bool | false | Natural scrolling for those views |
| GridScaleBasis | enum physical/resolution | physical | Grid size follows real screen size or pixel height |
| GridSearchAlign | enum center/start | center | Short result row centred or at start |
| GridPageMarkers | bool | true | Edge markers for previous/next page |
| GridFolderDim | int 0-100 | 12 | Darkening of the blurred tiles behind an open folder |
| GridFolderOpacity | int 10-100 | 48 | Opacity of the open folder panel |
| GridAnimation | enum FadeDown/FadeUp/Scale/Fade/FollowStyle | FadeDown | Entrance of the app grid |
| GridShowWorkspaces | bool | false | Workspace thumbnails in the app grid |
| GridStack | string | Search:0:0,Apps:0:0,Thumbnails:0:0 | App grid elements in order, same format |
| GridWorkspaceScale | int 2-30 | 8 | Their size |
| GridRowGapAuto | bool | true | Spread the free space evenly between rows |
| GridRowGap | int 0-200 | 24 | Gap between application tiles vertically, in pixels at 1080p |
| GridColumnGapAuto | bool | true | Spread the free space evenly between columns |
| GridColumnGap | int 0-200 | 24 | Gap between application tiles horizontally, in pixels at 1080p |
| GridIconSize | int 32-128 | 96 | Grid icon size at 1080p, scales with screen |
| GridRowsAuto | bool | true | Fit as many rows as the icon size allows |
| GridRows | int 1-10 | 5 | Rows per page or strip in the application grid |
| GridMinColumns | int 1-16 | 4 | Auto-fit minimum columns (horizontal axis; swaps with rows on vertical) |
| GridMinRows | int 1-16 | 3 | Auto-fit minimum rows (horizontal axis) |
| GridShowFavoritesFirst | bool | true | Favorites first in the application grid |
| GridHidePinned | bool | true | Hide dock-pinned apps from the grid while the dock shows favourites |
| GridLabelGap | int 0-32 | 6 | Space between an app icon and its name, in pixels at 1080p |
| GridTilePadding | int 0-32 | 12 | Padding around icon and name inside a tile or folder block, in pixels at 1080p |
| GridFolders | bool | true | Application folders in the grid |
| GridFoldersFile | string | (empty) | Folder JSON path, empty = ~/.config/vantage/app-folders.json |
| Transition | enum fade/zoom/slide/none/gnome/cosmic (gnome, cosmic appended last) | gnome | Transition style, see docs/decisions/0019 |
| TransitionMs | int 0-5000 | 300 | Transition duration |
| TransitionEasing | enum OutCubic/OutQuad/InOutCubic/OutBack/Linear | OutCubic | Easing of open and close |
| TransitionStagger | bool | true | Elements enter slightly staggered |
| AppGridTransitionMsAuto | bool | true | Use the same duration as the overview |
| AppGridTransitionMs | int 50-5000 | 300 | Application grid open and close duration in milliseconds |
| WorkspaceSwitchTransition | enum Slide/Fade/None | Slide | Workspace switch animation in the overview |
| WorkspaceSwitchMs | int 0-2000 | 240 | Workspace switch duration |
| PanelInOverview | enum Hidden/Overlay/Panel | Panel | Which panels persist in the overview/grid (Panel = only the one on PanelEdge) |
| OverviewPanelBackground | enum transparent/translucent/panel | transparent | Panel background over the overview |
| GridPanelBackground | enum transparent/translucent/panel | transparent | Same over the grid |
| PanelBackgroundOpacity | int 0-100 | 70 | Translucent background opacity |
| PanelTransparencyCutoff | int 5-98 | 88 | Alpha cut between panel background and widgets |
| OverviewPanelOpacity | int 0-100 | 100 | Opacity of the persisting panel in the overview |
| GridPanelOpacity | int 0-100 | 100 | Same in the app grid |
| DesktopPanelBackground | enum Theme/Apps/Fixed/Transparent | Theme | Desktop panel background (apply-panel-look.py) |
| DesktopPanelTint | string | #232629 | Fixed desktop panel colour |
| DesktopPanelOpacity | int 0-100 | 85 | Fixed desktop panel opacity |
| PanelHeight | int 16-64 | 28 | Panel height (apply-panel.sh) |
| PanelOpacity | enum Adaptive/Opaque/Translucent | Translucent | Panel desktop background |
| DashOpacity | enum Adaptive/Opaque/Translucent | Translucent | Dash panel desktop background |
| ShowOverviewDock | bool | true | Overview-only dock inside the overview |
| ShowGridDock | bool | true | Overview dock visible in the app grid |
| OverviewDockOpacityAuto | bool | false | Follow the theme |
| OverviewDockOpacity | int 0-100 | 0 | Dock background opacity in the overview, in percent |
| OverviewDockBorderWidthAuto | bool | false | Follow the theme |
| OverviewDockBorderWidth | int 0-8 | 0 | Dock border width in the overview, in pixels |
| OverviewDockBorderOpacityAuto | bool | true | Follow the theme |
| OverviewDockBorderOpacity | int 0-100 | 15 | Dock border opacity in the overview, in percent |
| OverviewDockTintAuto | bool | true | Follow the theme (use the theme background colour) |
| OverviewDockTint | string | #202020 | Dock background tint colour in the overview |
| GridDockOpacityAuto | bool | false | Follow the theme |
| GridDockOpacity | int 0-100 | 0 | Dock background opacity in the application grid, in percent |
| GridDockBorderWidthAuto | bool | false | Follow the theme |
| GridDockBorderWidth | int 0-8 | 0 | Dock border width in the application grid, in pixels |
| GridDockBorderOpacityAuto | bool | true | Follow the theme |
| GridDockBorderOpacity | int 0-100 | 15 | Dock border opacity in the application grid, in percent |
| GridDockTintAuto | bool | true | Follow the theme (use the theme background colour) |
| GridDockTint | string | #202020 | Dock background tint colour in the application grid |
| OverviewDockShowRunning | bool | true | Running apps in the overview dock |
| DockPinsFile | string | (empty) | Dock pin JSON path, empty = ~/.config/vantage/dock-pins.json |
| DockEdge | enum top/bottom/left/right | bottom | Overview dock edge (also panel location for apply-dock.sh) |
| DockSize | int | 48 | Dock icon size |
| MenuButton | bool | true | Persistent menu button |
| DockThumbnails | bool | false | Tiny window thumbnails above running apps in the dock |
| DockThumbnailSize | int 24-240 | 56 | Their width in px |
| ShowFavorites | bool | true | Favorites in dock |
| SuperTapAction | enum overview/grid/none | overview | Super with nothing open |
| SuperDoubleAction | enum grid/close/none | grid | Super in the overview |
| SuperInGridAction | enum close/overview/none | close | Super in the grid |
| EmptyWorkspaceOverview | bool | true | Open overview when the last window closes |
| DynamicWorkspaces | bool | true | One empty workspace at the end, other empties removed (script) |
| OneWindowPerApp | bool | false | Focus-or-raise instead of new window |
