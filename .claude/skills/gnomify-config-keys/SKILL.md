---
name: gnomify-config-keys
description: Rules and the canonical list for Gnomify configuration keys (KConfigXT main.xml). Use when adding, renaming or documenting any option.
---

# Config key rules
- Single source of truth: `effect/contents/config/main.xml`. QML reads values via `effect.configuration.<key>` / `KWin.Effect` config.
- Group `Effect-gnomify` in `kwinrc`. Keys UpperCamelCase (KWin convention, as in the Cube effect), enum choices UpperCamelCase in `<choices>`.
- Every key needs a default, a `<label>`, and a row in the README option table. Add them in the same commit as the code.
- Renames need a migration note in `docs/decisions/`.

# Canonical keys (planned)
| Key | Type | Default | Meaning |
|---|---|---|---|
| Layout | enum gnome/cosmic/side | gnome | Overview layout engine |
| Placement | enum top/bottom/left/right | top | Where the workspace strip or window area sits |
| ShowWorkspaces | bool | true | Workspace strip on or off |
| ShowWorkspaceDots | bool | false | Workspace dots indicator (pill = current) |
| WorkspaceBackground | enum wallpaper/flat/none | wallpaper | Workspace backdrop |
| WorkspaceWallpapers | stringlist | empty | Image per workspace (entry N = workspace N+1, empty = Plasma wallpaper) |
| WorkspaceWallpaperSync | bool | false | Apply the workspace wallpaper to the real desktop on switch (script) |
| MiniWindows | int | 4 | Window previews per strip thumbnail, 0 hides |
| ShowStripWithBoxes | bool | false | Small thumbnail strip above the boxes |
| WorkspaceThumbnailScale | int -1..40 | -1 | Strip thickness, percent of shorter screen side; 0 hides strip, -1 auto (13, or hidden / 6 with boxes) |
| WorkspaceThumbnailLabels | enum None/Number/Name | None | Label on strip thumbnails |
| WorkspaceThumbnailCloseButton | bool | false | Hover x removing an empty workspace (never the last) |
| WorkspaceThumbnailSpacing | int 0-64 | 8 | Gap between strip thumbnails (px) |
| WorkspaceThumbnailRadius | int 0-48 | 5 | Strip thumbnail corner radius (px) |
| WorkspaceBoxes | bool | true | Gnome/Side: workspaces as boxes with wallpaper and windows (carousel), strip hidden |
| WorkspaceBoxScale | int 50-100 | 80 | Current box size, percent of the window area |
| WorkspaceBoxSpacing | int 0-200 | 24 | Gap between boxes in px |
| ShowSearch | bool | true | Search bar on or off |
| SearchPlacement | enum Top/Bottom/Left/Right | Top | Search bar position next to the windows |
| TopBarEdge | enum Top/Bottom/Left/Right | Top | Edge of the persisting panel / top bar |
| SearchMode | enum View/Windows | View | Search view or window-grid filter only |
| SearchIncludeWindows | bool | true | Windows group in the search view |
| SearchMaxResults | int 5-50 | 20 | Max results in the search view |
| GridColumns | int 0-16 | 0 | 0 = auto-fit columns, else exactly N |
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
| GridWorkspacesPlacement | enum AboveDock/AboveSearch | AboveDock | Their position in the grid |
| GridWorkspaceScale | int 2-30 | 8 | Their size |
| GridRowGap | int 0-200 | 0 | Vertical gap between grid tiles, 0 = spread evenly |
| GridColumnGap | int 0-200 | 0 | Horizontal gap between grid tiles, 0 = spread evenly |
| GridIconSize | int 32-128 | 96 | Grid icon size at 1080p, scales with screen |
| GridRows | int 0-10 | 0 | 0 = auto-fit rows, else exactly N |
| GridMinColumns | int 1-16 | 4 | Auto-fit minimum columns (horizontal axis; swaps with rows on vertical) |
| GridMinRows | int 1-16 | 3 | Auto-fit minimum rows (horizontal axis) |
| GridShowFavoritesFirst | bool | true | Favorites first in the application grid |
| GridFolders | bool | true | Application folders in the grid |
| GridFoldersFile | string | (empty) | Folder JSON path, empty = ~/.config/gnomify/app-folders.json |
| Transition | enum fade/zoom/slide/none/gnome/cosmic (gnome, cosmic appended last) | gnome | Transition style, see docs/decisions/0019 |
| TransitionMs | int 0-5000 | 250 | Transition duration |
| TransitionEasing | enum OutCubic/OutQuad/InOutCubic/OutBack/Linear | OutCubic | Easing of open and close |
| TransitionStagger | bool | true | Elements enter slightly staggered |
| AppGridTransitionMs | int 0-5000 | 0 | App grid duration, 0 = TransitionMs |
| WorkspaceSwitchTransition | enum Slide/Fade/None | Slide | Workspace switch animation in the overview |
| WorkspaceSwitchMs | int 0-2000 | 200 | Workspace switch duration |
| PanelInOverview | enum Hidden/Overlay/TopBar | TopBar | Which panels persist in the overview/grid (TopBar = only the top one) |
| OverviewPanelTransparent | bool | true | Panel over the overview without its background |
| GridPanelTransparent | bool | true | Same over the grid |
| PanelTransparencyCutoff | int 5-98 | 88 | Alpha cut between panel background and widgets |
| OverviewPanelOpacity | int 0-100 | 100 | Opacity of the persisting panel in the overview |
| GridPanelOpacity | int 0-100 | 100 | Same in the app grid |
| TopBarHeight | int 16-64 | 28 | Top bar height (apply-topbar.sh) |
| TopBarOpacity | enum Adaptive/Opaque/Translucent | Translucent | Top bar desktop background |
| DashOpacity | enum Adaptive/Opaque/Translucent | Translucent | Dash panel desktop background |
| ShowOverviewDock | bool | true | Overview-only dock inside the overview |
| ShowGridDock | bool | true | Overview dock visible in the app grid |
| OverviewDockOpacity | int -1..100 | 0 | Dock background opacity per mode, -1 = theme |
| OverviewDockBorderWidth | int -1..8 | 0 | Dock border width per mode, -1 = theme |
| OverviewDockBorderOpacity | int -1..100 | -1 | Dock border opacity per mode, -1 = theme |
| OverviewDockTint | string | empty | Dock tint colour per mode, empty = theme |
| GridDockOpacity | int -1..100 | 0 | Dock background opacity per mode, -1 = theme |
| GridDockBorderWidth | int -1..8 | 0 | Dock border width per mode, -1 = theme |
| GridDockBorderOpacity | int -1..100 | -1 | Dock border opacity per mode, -1 = theme |
| GridDockTint | string | empty | Dock tint colour per mode, empty = theme |
| OverviewDockShowRunning | bool | true | Running apps in the overview dock |
| DockEdge | enum top/bottom/left/right | bottom | Overview dock edge (also panel location for apply-dock.sh) |
| DockSize | int | 48 | Dock icon size |
| MenuButton | bool | true | Persistent menu button |
| DockThumbnails | bool | false | Tiny window thumbnails above running apps in the dock |
| DockThumbnailSize | int 24-240 | 56 | Their width in px |
| ShowFavorites | bool | true | Favorites in dock |
| SuperTapAction | enum overview/grid/none | overview | First Super tap |
| SuperDoubleAction | enum overview/grid/none | grid | Second Super tap |
| EmptyWorkspaceOverview | bool | true | Open overview when the last window closes |
| DynamicWorkspaces | bool | true | One empty workspace at the end, other empties removed (script) |
| OneWindowPerApp | bool | false | Focus-or-raise instead of new window |
