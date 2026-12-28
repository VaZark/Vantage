# Vantage reference

Every option, script and behaviour in detail. The short introduction is in the [README](../README.md).

A configurable workspace and application overview for KDE Plasma 6 (KWin, Wayland; `main` targets only the latest release): a window overview with workspace boxes or thumbnails, search, an app grid with folders, and a dock, with the overview and app grid arranged by a primary axis and element order, and the dock on any edge. It is a KWin effect plus a KWin script, a workspace indicator applet and settings pages in System Settings; nothing in KDE is patched or forked.

## System Settings

Enable the effect under System Settings > Workspace Behavior > Desktop Effects (Window Management > Vantage Overview) and use the settings button next to it: every effect setting is there with a navigation list of sections on the left (Overview, Workspace thumbnails, Workspace dots, Search, Dock, Panels, Application grid, Animation, Keys) and the chosen section on the right, with native controls. The script's own settings (empty-workspace overview, dynamic workspaces, one window per app, wallpaper sync) are under KWin Scripts. The pages are generated from the settings schemas by `scripts/gen-config-ui.py`; run it after adding a setting and commit the result. Lists such as per-workspace wallpapers are edited in the config file (`kwriteconfig6`) only.

## Presets

`scripts/apply-preset.sh <name>` writes a preset from `presets/` into the effect settings (`--list` shows them, `--dry-run` previews, `--group` targets another settings group). Popular desktops: `gnome`, `ubuntu`, `gnome-vertical`, `cosmic`, `cosmic-horizontal`, `plasma`, `elementary`. Also: `workspace-boxes` (the default look: workspaces as boxes in a carousel), `strip-and-windows` (thumbnail strip on top, windows below), `side-dash-and-strip` (vertical dash on the left, vertical strip on the right), `flat-windows` (flat windows only, scrolling app library). They only set the keys they name, and the previous values are saved to `~/.local/state/vantage/preset-backup-*.conf`, which is itself a preset (`--file`) to go back.

## Backup and move settings

`scripts/vantage-settings.sh export [FILE]` writes every effect setting, the script's settings and the app folders file (`~/.config/vantage/app-folders.json`) to one `.tar.gz`; `import FILE [--dry-run]` puts them back on this or another machine (previous values are saved by `apply-preset.sh`, an existing folders file is renamed `.bak-<time>`). Plasma's favourites and panel layouts are not included.

## Reset to defaults

GUI: the Vantage Launcher applet's Configure dialog > Reset and dock > Reset all settings…, with a choice of starting point (Defaults or any preset). CLI: `scripts/vantage-settings.sh reset [PRESET]` (`vantage_config.py presets` lists them). Every key is deleted so the schema defaults apply, then the preset (if any) is applied. The values from before are saved to `~/.local/state/vantage/reset-backup-<time>.conf`; `scripts/apply-preset.sh --file <that file>` puts them back.

## Install
```
scripts/install.sh
kwriteconfig6 --file kwinrc --group Plugins --key vantageEnabled true
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage
```
`scripts/install.sh --enable` does the two `kwriteconfig6` steps for the effect and for the script (`vantage-script`); without the script there are no dynamic workspaces, no empty-workspace overview and no one-window-per-app.
Toggle with `Meta+Shift+G`, or take over Super as below. Remove with `scripts/install.sh --uninstall`.

After updating the checkout, run `scripts/upgrade.sh` instead: it moves settings saved under retired names, removes links to retired applets and refreshes the others (the launcher applet only if it was already linked). `scripts/install.sh` does not migrate anything.

## Options
All options live in `effect/contents/config/main.xml` (group `Effect-vantage` in `kwinrc`).

| Key | Default | Meaning |
|---|---|---|
| WorkspaceOrientation | Horizontal | Which way the workspaces run in the overview and slide when switching: Horizontal or Vertical |
| ThumbnailsPosition | Auto | Edge of the thumbnail strip: Auto (top for horizontal workspaces, left for vertical), Top, Bottom, Left, Right |
| SearchPosition | Top | Edge of the search bar: Top, Bottom, Left, Right (a narrow column on a side) |
| DotsPosition | Auto | Edge of the workspace dots: Auto (as for thumbnails), Top, Bottom, Left, Right |
| OverviewStack | Thumbnails:0:0,Search:0:0,Dots:0:0 | `Name:edge margin:centre margin` entries (Thumbnails, Search, Dots) from the outermost inwards. The dock takes its edge first, then each element takes room off its own edge of what is left: an earlier one is further out and owns the corners. Unknown or repeated names are ignored, a missing element goes where it stands by default. The applet's Configure dialog shows it as a reorderable list |
| ShowWorkspaces | true | Show the workspace thumbnail strip (Gnome, Side), with or without the workspace boxes |
| ShowWorkspaceDots | false | GNOME-style dots indicator (pill = current workspace), on `DotsPosition`; innermost on their edge they hug the workspace box |
| WorkspaceDotsGap | 18 | Space around the dots in pixels, and to the workspace box when they hug it; the margins of the Dots entry add to it |
| WorkspaceBackground | Wallpaper | Wallpaper, Flat or None: backdrop and workspace thumbnails |
| WorkspaceWallpapers | (empty) | List: entry N is the image (path or URL) for workspace N+1; an empty entry uses the Plasma wallpaper. Edit with `scripts/workspace-wallpaper.sh` |
| WorkspaceWallpaperSync | false | Also set the real desktop wallpaper to the current workspace's when switching (script, via plasmashell) |
| MiniWindows | 4 | Window previews per workspace thumbnail (maximum count, minimized included), arranged like the big overview; 0 hides them |
| WorkspaceThumbnailScaleAuto | true | Choose the thumbnail size automatically (13 percent of the screen, or 6 percent next to the workspace boxes) |
| WorkspaceThumbnailScale | 8 | Workspace thumbnail size, percent of the screen's shorter side (0 hides the strip) |
| WorkspaceThumbnailLabels | None | None, Number or Name: workspace number or desktop name on the thumbnail |
| WorkspaceThumbnailCloseButton | false | Small x on a hovered thumbnail that removes that workspace; only offered for empty workspaces, never the last one |
| WorkspaceBackgroundTint | (empty) | Colour of the Flat workspace backdrop as #RRGGBB; empty follows the theme |
| WorkspaceThumbnailSpacing | 8 | Gap between thumbnails in pixels, 0-64 |
| WorkspaceThumbnailRadius | 5 | Thumbnail corner radius in pixels, 0-48 |
| WorkspaceBoxes | true | Each workspace is a rounded box with its own wallpaper and windows, current one large in the middle, neighbours peeking in (carousel; vertical along the horizontal axis). The thumbnail strip (`ShowWorkspaces`) is separate. false = one shared window grid |
| WorkspaceBoxScaleAuto | true | The current workspace box fills the space that the dock, panel, strip, search and dots leave, centred there, with its neighbours peeking in. Off = the size of `WorkspaceBoxScale` |
| WorkspaceBoxScale | 80 | With `WorkspaceBoxScaleAuto` off: size of the current workspace box, percent of the whole overview area (without dock and panels). Strip, search and dots use the room around it; it shrinks only by what does not fit |
| WorkspaceBoxSpacing | 24 | Gap between boxes in pixels (0-200) |
| ShowSearch | true | Search bar on or off |
| PanelEdge | Auto | Edge of the panel that persists into the overview/grid (PanelInOverview Panel) and where `apply-panel.sh` creates it: Auto (the only panel wherever it is; with several panels, Top; `apply-panel.sh` then uses Top), Top, Bottom, Left or Right |
| SearchMode | View | View (typing opens a dedicated GNOME-style search view with KRunner results) or Windows (typing only filters the window grid) |
| SearchIncludeWindows | true | Open windows as the last group in the search view |
| SearchMaxResults | 20 | Maximum results in the search view (5-50) |
| GridColumnsAuto | true | Fit as many columns as the icon size allows |
| GridColumns | 7 | Columns in the application grid |
| GridMode | Pages | Scroll (continuous) or Pages (snapping pages with dots) |
| GridOrientation | Auto | Auto (vertical scroll, horizontal pages), Vertical (scroll down / stacked pages) or Horizontal (scroll sideways / side-by-side pages), for both modes |
| ScrollSpeed | 100 | Wheel and touchpad scroll speed in percent (25-400): grid and folders, search results |
| ScrollNatural | false | Natural scrolling (content follows the fingers) for the same views |
| GridScaleBasis | Physical | What sizes the grid: Physical (real screen size from the display, 96 px icon = 96 dpi) or Resolution (screen height, 1080p = 1). Clamped to 0.75x-2x |
| GridSearchAlign | Center | A result list shorter than one row (e.g. a search) sits centred (Center) or at the start edge (Start) of the first row |
| GridPageMarkers | true | GNOME-style edge markers (click to turn the page) where a previous / next page exists, Pages mode |
| GridDragPageDelay | 600 | Rest a dragged icon on a page marker this long (ms, 0-3000) to turn the page, in the grid and in folders; 0 = never |
| GridAnimation | FadeDown | How the app grid appears: FadeDown (fades in while moving down), FadeUp, Scale, Fade, SlideUp (rises from the bottom edge and slides back down on close), SlideDown (comes from the top), or FollowStyle (the transition style decides); None: it just appears. Opening and leaving a folder animate the same way (the Slide choices fade) |
| GridBackground | Blur | Backdrop of the app grid: Blur (the blurred wallpaper) or Solid (a flat colour) |
| GridBackgroundTint | (empty) | Colour of the Solid grid backdrop as #RRGGBB; empty follows the theme |
| GridPadding | 0 | Space between the screen edge and the grid in pixels at 1080p; 0 = automatic (5 % of the width) |
| GridLabelSize | 110 | Size of the app names under the icons, percent of the interface font (50-200). 110 matches GNOME Shell's 11 pt label next to KDE's 10 pt |
| GridLabelGap | 6 | Space between an app icon and its name, in pixels at 1080p (0-32); also used by folders and the open folder. 6 is GNOME Shell's `$base_padding` |
| GridTilePadding | 12 | Padding around the icon and name inside an app's hover tile or a folder's block, in pixels at 1080p (0-32). 12 is GNOME Shell's overview tile padding (`$base_padding * 2`) |
| GridSwipeThreshold | 50 | Pages mode: how far a drag or swipe must go to change page, percent of the page (5-50) |
| GridFlickVelocity | 0 | Pages mode: a flick faster than this (px/s) changes the page whatever its length; 0 = off |
| GridShowWorkspaces | false | Also show the workspace thumbnails in the app grid |
| GridShowSearch | true | The application grid's search field; off, typing does not filter and the arrow keys still move |
| GridStack | Search:0:0,Apps:0:0,Thumbnails:0:0 | The application grid as a stack from the top: Search, Apps and Thumbnails (shown with GridShowWorkspaces), same format as OverviewStack |
| GridWorkspaceScale | 8 | Their size, percent of the screen's shorter side (2-30) |
| GridRowGapAuto | true | Spread the free space evenly between rows |
| GridRowGap | 24 | Gap between application tiles vertically, in pixels at 1080p |
| GridColumnGapAuto | true | Spread the free space evenly between columns |
| GridColumnGap | 24 | Gap between application tiles horizontally, in pixels at 1080p |
| GridIconSizeAuto | true | Choose the grid icon size from the screen: 96 px at 96 dpi times the display scale (GridScaleBasis), kept within 85-115 percent so a dense laptop panel does not draw 150 px icons. Worked out for each output from its own display, never copied between screens. Off = GridIconSize |
| GridIconSize | 96 | Grid icon size in px at 96 dpi (32-128), used when GridIconSizeAuto is off; scales per GridScaleBasis |
| GridRowsAuto | true | Fit as many rows as the icon size allows |
| GridRows | 5 | Rows per page or strip in the application grid |
| GridMinColumns | 4 | Fewest columns auto-fit uses on the horizontal axis; swaps with GridMinRows on the vertical axis (3 x 4). The icon shrinks if the minimum does not fit |
| GridMinRows | 3 | Fewest rows auto-fit uses on the horizontal axis |
| GridShowFavoritesFirst | true | Plasma favorites first in the application grid, then A-Z |
| GridHighlightAccent | false | Accent-coloured hover and selection highlight on app cells; off = neutral translucent text colour like GNOME |
| GridHidePinned | true | Leave apps pinned to the dock out of the application grid, in folders too, only while the grid or the overview shows the dock with its favourites (`ShowGridDock` or `ShowOverviewDock`, and `ShowFavorites`); a search still finds them |
| GridFolders | true | Application folders in the grid (both modes) |
| GridDragFolderDelay | 600 | Rest a dragged icon on a folder this long (ms, 0-3000) to open it, or on an open folder's header to go back, still holding it; 0 = never |
| GridFoldersFile | (empty) | JSON file holding the folders; empty = `~/.config/vantage/app-folders.json` |
| Transition | Gnome | Gnome (windows zoom out, strip slides in, dash fades), Cosmic (fade and scale), Fade, Zoom, Slide, None |
| TransitionMs | 300 | Open and close duration (0-5000) |
| TransitionEasing | OutCubic | OutCubic, OutQuad, InOutCubic, OutBack, Linear |
| TransitionStagger | true | Strip, search bar and dock start slightly after the windows |
| AppGridTransitionMsAuto | true | Use the same duration as the overview |
| AppGridTransitionMs | 300 | Application grid open and close duration in milliseconds |
| WorkspaceSwitchTransition | Slide | Animation when switching workspace in the overview: Slide, Fade, None |
| WorkspaceSwitchMs | 240 | Workspace switch duration (0-2000) |
| PanelInOverview | Panel | Which Plasma panels stay visible in the overview and grid: Hidden (none), Panel (only the panel on `PanelEdge`), Overlay (all). With one panel TopBar and Overlay look the same. Drawn as live, non-clickable thumbnails |
| OverviewPanelBackground | Transparent | Background of the panel over the overview: Transparent (widgets only), Translucent (the colour scheme's window colours, like Dolphin, at `PanelBackgroundOpacity`) or Panel (its own look) |
| GridPanelBackground | Transparent | Same over the app grid |
| PanelBackgroundOpacity | 70 | Opacity of the Translucent background, in percent |
| PanelTransparencyCutoff | 88 | How opaque a panel pixel must be to count as a widget, not background (5-98 %); lower it if background shows, raise it if icons look eaten. Needs the panel in Translucent mode |
| OverviewPanelOpacity | 100 | Opacity (0-100 %) of that panel in the overview |
| GridPanelOpacity | 100 | Opacity (0-100 %) of that panel in the app grid |
| DesktopPanelBackground | Theme | Background of the desktop panels (the overview has its own, above): Theme (Plasma theme), Apps (the colour scheme's window colours, like Dolphin; re-run the script after changing scheme), Fixed (`DesktopPanelTint` at `DesktopPanelOpacity`), Transparent. Applied by `scripts/apply-panel-look.py` |
| DesktopPanelTint | #232629 | Colour of the Fixed desktop panel background. The panel shows less than this colour plus the wallpaper and the theme's own layers, so match a target by measuring: on this machine tint `#0E0B0D` at 85 % shows exactly the Breeze titlebar colour `#272C31` (kdeglobals `[WM]` `activeBackground`) while the overview and grid stay transparent |
| DesktopPanelOpacity | 85 | Opacity (0-100 %) of the Apps and Fixed desktop panel background. Keep it below `PanelTransparencyCutoff`: the overview tells a panel's background from its widgets by opacity, so a background at or above the cutoff stays visible there. For a desktop panel almost the window colour (95) and a transparent one in the overview and grid, set `PanelTransparencyCutoff` to 98 |
| DesktopPanelShadow | true | Keep the desktop panel shadow; off removes it in every mode (the GNOME panel has none). Applied by `scripts/apply-panel-look.py` |
| PanelHeight | 28 | Height in px of the panel created by `scripts/apply-panel.sh` |
| PanelOpacity | Translucent | Desktop background of the panel: Adaptive, Opaque or Translucent (Plasma panel opacity) |
| DashOpacity | Translucent | Desktop background of the dash panel made by `apply-dock.sh --create-dock` |
| ShowOverviewDock | true | Show the overview dock while the overview is open |
| ShowGridDock | true | Show the overview dock while the application grid is open |
| OverviewDockOpacityAuto | false | Follow the theme |
| OverviewDockOpacity | 0 | Dock background opacity in the overview, in percent |
| OverviewDockBorderWidthAuto | false | Follow the theme |
| OverviewDockBorderWidth | 0 | Dock border width in the overview, in pixels |
| OverviewDockBorderOpacityAuto | true | Follow the theme |
| OverviewDockBorderOpacity | 15 | Dock border opacity in the overview, in percent |
| OverviewDockTintAuto | true | Follow the theme (use the theme background colour) |
| OverviewDockTint | #202020 | Dock background tint colour in the overview |
| GridDockOpacityAuto | false | Follow the theme |
| GridDockOpacity | 0 | Dock background opacity in the application grid, in percent |
| GridDockBorderWidthAuto | false | Follow the theme |
| GridDockBorderWidth | 0 | Dock border width in the application grid, in pixels |
| GridDockBorderOpacityAuto | true | Follow the theme |
| GridDockBorderOpacity | 15 | Dock border opacity in the application grid, in percent |
| GridDockTintAuto | true | Follow the theme (use the theme background colour) |
| GridDockTint | #202020 | Dock background tint colour in the application grid |
| OverviewDockShowRunning | true | Running apps in the overview dock |
| DockEdge | Bottom | Edge of the overview dock; also the panel location for `apply-dock.sh` |
| DockSizeAuto | true | Choose the overview dock icon size from the screen: 48 px at 96 dpi times the display's real-size scale, kept within 85-115 percent, per output. Off = DockSize. Only the overview dock follows it; the real Plasma panel (`apply-dock.sh`) always uses DockSize |
| DockSize | 48 | Icon size of the overview dock when DockSizeAuto is off; panel thickness is `DockSize + 8` for `apply-dock.sh` |
| MenuButton | true | Menu button in the overview dock (opens the application grid) |
| DockThumbnails | false | Tiny live window thumbnail above each running app in the overview dock (testing aid) |
| DockThumbnailSize | 56 | Width in px of those thumbnails |
| DockOverflow | Shrink | Too many apps for the screen: Shrink (icons get smaller, down to 16 px) or Scroll (icons keep their size, the dock stops at the screen edge and the mouse wheel slides it) |
| DockMaxIcons | 0 | Most apps the overview dock shows, pinned first then running (0-60); 0 = no limit besides the screen width, where icons shrink to fit |
| DockPinsFile | (empty) | JSON file holding the dock's pinned apps; empty = `~/.config/vantage/dock-pins.json` |
| DockFavoritesSource | Auto | Where the overview dock's pinned apps come from: Auto (Vantage's own pin list once it exists, until then the panel's pinned apps), Favorites (the pin list only), or Panel |
| GestureFingers | 0 | Touchpad swipe with this many fingers (3-5): up opens the overview, then the app grid; down goes back and closes. 0 = off. 3 works without conflict (KWin uses 3 fingers only sideways). 4 fingers clashes with KWin's built-in Overview and Desktop Grid; turn those off first |
| GestureCommitAt | 50 | How far a swipe must go before lifting the fingers finishes it, in percent (10-100). The overview follows the fingers; lifting before this point springs it back. KWin itself only reports a swipe as done after about 27 mm, so the effect treats a lift past this share as done too. 100 = only a complete swipe counts |
| GestureTouchscreen | false | The same swipes on a touchscreen |
| ShowFavorites | true | Pinned apps in the overview dock |
| SuperTapAction | Overview | Super with nothing open: Overview, Grid, None |
| SuperDoubleAction | Grid | Super in the overview: Grid, Close, None |
| SuperInGridAction | Close | Super in the application grid: Close, Overview, None |
| EmptyWorkspaceOverview | true | Overview when last window closes |
| DynamicWorkspaces | true | GNOME-style dynamic workspaces: always one empty workspace at the end, other empty ones removed (needs the Vantage script). false = the fixed number from System Settings |
| OneWindowPerApp | false | Focus-or-raise |

`WorkspaceOrientation`, `ThumbnailsPosition`, `SearchPosition`, `DotsPosition`, `OverviewStack`, `ShowWorkspaces`, `WorkspaceBackground`, `WorkspaceWallpapers`, `MiniWindows`, `WorkspaceThumbnailScale`, `WorkspaceThumbnailLabels`, `WorkspaceThumbnailCloseButton`, `WorkspaceThumbnailSpacing`, `WorkspaceThumbnailRadius`, `WorkspaceBoxes`, `WorkspaceBoxScaleAuto`, `WorkspaceBoxScale`, `WorkspaceBoxSpacing`, `ShowSearch`, `Transition`, `TransitionMs`, `TransitionEasing`, `TransitionStagger`, `AppGridTransitionMs`, `WorkspaceSwitchTransition`, `WorkspaceSwitchMs`, `ShowOverviewDock`, `OverviewDockShowRunning`, `DockEdge`, `DockSize`, `MenuButton` and `ShowFavorites` are read by the effect. The Super-key, empty-workspace and focus-or-raise keys are read by other components or are still to be wired.

In the overview: click a workspace thumbnail to switch to it (click the current one to close), drop a window on a thumbnail to move it, mouse wheel or PageUp/PageDown change workspace, type to open the search view (Esc clears it, a second Esc closes; Up/Down/Tab move, Enter runs). See `docs/decisions/0004-reuse-kwin-windowheap.md`.


## Workspace indicator
GNOME's dots-and-pill indicator: one small dot per workspace, a wide pill for the current one; click switches, scroll cycles. It exists twice, both original Vantage code: `effect/contents/ui/WorkspaceDots.qml` in the overview (`ShowWorkspaceDots`, `DotsPosition`), and a small panel applet in `plasmoid/vantage-launcher/`. Install the applet link with `scripts/install.sh --install-plasmoid` (removed by `--uninstall`), then add it to a panel yourself; Vantage never edits your panels. The applet's Configure dialog has two options. **Appearance** (`Indicator` by default, or `Button`) chooses what it shows on the panel: the dots-and-pill indicator, or a classic launcher menu button (Kickoff's `start-here-kde` icon, as thick as the panel, drawn like Kickoff's own panel button; a click runs the same Super flow as the key, see "Super key" below). The value is stored as a number, 0 for the indicator and 1 for the button, which is what the dropdown writes. "Open the Vantage overview on middle-click" (indicator only) calls `VantageOverviewOpen`. Both are per applet, so a second copy on another panel can look different. The same dialog also holds every overview setting, one page per section (Overview, Workspaces, Workspace thumbnails, Search, Dock, Panels, Application grid, Animation, Keys, Behaviour), laid out like the Vantage page in Desktop Effects and built from the same data (`settings/vantage_config.py`, `settings/groups.json`). A change is written to kwinrc at once and KWin reloads the effect; the dialog's Apply button is not needed. These pages run `settings/vantage_config.py` found through the installed applet link, so they need `--install-plasmoid`. A last page, "Reset and dock", resets every option (optionally to a preset) and applies the dock to the panel, the same as `scripts/vantage-settings.sh reset` and `scripts/apply-dock.sh`; with several panels you pick which one the dock is applied to (the script alone takes the panel holding the Icons-only Task Manager). The indicator follows the panel's orientation: on a vertical panel the dots and pill run top to bottom. When panel windows overlap (two panels on the same spot) the overview draws only the top one, so nothing is doubled. See `docs/decisions/0012-workspace-indicator.md`.

## Workspace wallpapers
Plasma has one wallpaper per activity, not per workspace. Vantage shows a wallpaper per workspace in the overview: each tile uses its own image and the blurred backdrop follows the current workspace with a crossfade. `WorkspaceBackground` Flat/None still apply. An empty entry uses the Plasma wallpaper. Nothing touches your real wallpaper unless you turn Sync on.
```
scripts/workspace-wallpaper.sh --list
scripts/workspace-wallpaper.sh --set 2 ~/Pictures/forest.jpg   # workspace 2; "" clears it
scripts/workspace-wallpaper.sh --sync on      # also set the desktop wallpaper when switching (KWin script)
scripts/workspace-wallpaper.sh --apply-current
scripts/workspace-wallpaper.sh --restore      # original Plasma wallpaper back, Sync off
```
`--sync on` first saves your current wallpaper (plugin and image) to `~/.local/state/vantage/workspace-wallpaper.original`; empty entries, `--sync off` and `--restore` put it back. The script changes the desktop through plasmashell and skips it if the desktop already shows the image. Both keys are mirrored in `[Script-vantage-script]` and the CLI writes both. Paths with commas are not supported. See `docs/decisions/0010-workspace-wallpapers.md`.

## Overview dock
The overview has its own GNOME-style dock (`ShowOverviewDock`, default on): a rounded translucent dash on `DockEdge`, icons of size `DockSize`. It is drawn by the effect, only while the overview is open, and is separate from your desktop panel. Left to right: pinned apps, running apps (a dot marks an app that is running; one icon per application, a pinned app that is running appears once), then the menu button (`MenuButton`), which opens the application grid. Click a running app to raise it and leave the overview, click a pinned app that is not running to launch it, middle-click for a new instance. The workspace strip, window grid and app grid leave room for it.
- Pinned apps (`ShowFavorites`) are Vantage's own list in `~/.config/vantage/dock-pins.json` (`DockPinsFile`; pin and unpin from the right-click menu or by dragging; see `docs/decisions/0039-own-pin-store.md`). Until that file exists the dock shows the pinned launchers of your panel's Icons-only Task Manager (read from `plasma-org.kde.plasma.desktop-appletsrc`, never written). Running apps (`OverviewDockShowRunning`) come from KWin's window list.
- It never touches your real panels unless you run the panel scripts, and the desktop panel is not shown in the overview unless `PanelInOverview=Overlay` (the default `Panel` keeps only the panel on `PanelEdge`, which with Auto is your only panel wherever it sits).
- `scripts/apply-panel.sh --create` (`--remove`, `--dry-run`, `--backup`) adds a slim panel on `PanelEdge` (Top for Auto) with the Vantage workspace dots, a system tray and a digital clock, in KDE's usual order (pager left, tray and clock right). Install the applet first with `scripts/install.sh --install-plasmoid`. To get "overview dock in the overview, nothing else" and also hide the panel on the desktop, run `scripts/apply-dock.sh --hide-original` (or `--autohide` on the dock panel); the overview dock is independent of that. See `docs/decisions/0014-overview-dock.md`.

## Desktop panel and dock
The dock options also configure your normal Plasma panel (the desktop one, not the overview dock; see `docs/decisions/0005-dock-uses-native-panel.md`). Nothing changes until you run:
```
scripts/apply-dock.sh --dry-run             # show planned changes and the JS, change nothing
scripts/apply-dock.sh --inspect             # read-only: panels, widgets, launchers
scripts/apply-dock.sh --backup              # back up the panel config, then apply
scripts/apply-dock.sh --restore             # put the newest backup back (restarts plasmashell)
scripts/install.sh --apply-dock --dry-run   # same script via the installer
```
- **DockEdge** sets the panel location; **DockSize** sets thickness to `DockSize + 8` px.
- **MenuButton** false removes the launcher applet (kickoff, kicker, kickerdash or simplemenu); true re-adds it (at the end of the panel, same type as removed, else kickoff).
- **ShowFavorites** false empties the task manager's pinned launchers; true restores them. Originals are kept in `~/.local/state/vantage/`.
- `--floating` / `--no-floating` set panel floating (there is no config key for it). Without them it is left alone.
- The target is the panel holding the Icons-only Task Manager, or `--panel ID`. Other panels are never touched.

### Optional second dock
Keep your panel and add a GNOME-style dock (menu button, pinned favourites, running apps) next to it:
```
scripts/apply-dock.sh --create-dock --backup   # create, or update in place if it exists
scripts/apply-dock.sh --create-dock --dry-run  # print the JS, change nothing
scripts/apply-dock.sh --remove-dock            # delete the dock again
```
- A floating, centered, fit-to-content panel on `DockEdge`, thickness `DockSize + 8`, with your launcher (`MenuButton`) and an icon-only task manager. Pinned apps are copied from your panel (`ShowFavorites`), running apps show too.
- `--menu-position start|end` (default start), `--autohide [off|autohide|dodge]` (bare flag = dodge windows), `--hide-original` (also auto-hide your original panel; undone by `--remove-dock`).
- Re-running updates the same dock; its panel id is kept in `~/.local/state/vantage/dock-panel-id`. The overview mirrors it like any panel. See `docs/decisions/0011-dock-preset.md`.
- Verified live: create, re-run (no duplicate), remove (original panel config unchanged). Only dry-run checked: `--autohide`, `--hide-original`, `--menu-position end`.

Backups go to `~/.local/state/vantage/plasma-org.kde.plasma.desktop-appletsrc.<timestamp>`. Status: `--dry-run` and `--inspect` are verified on a live Plasma session; the write path and `--restore` have not been run live. Use `--backup` the first time.

## Application grid
`VantageGrid` (toggle) and `VantageGridOpen` (open only) are global shortcuts of the effect; bind them in System Settings, or let `SuperDoubleAction=Grid` open it from a second Super press. The app list, categories and launching come from Plasma's own Kicker `AppsModel` (`org.kde.plasma.private.kicker`), favorites from `KAStatsFavoritesModel`. Type to filter by name or description, arrows move, Enter or a click launches, Esc or Super closes. `GridMode` picks continuous Scroll or snapping Pages and `GridOrientation` the direction of both (wheel, touchpad, drag, arrows, PageUp/PageDown, Home/End, scrollbar or dots); `GridColumns` (0 = auto), `GridIconSize`, `GridRows` and `GridShowFavoritesFirst` and `GridHighlightAccent` shape it. Folders (`GridFolders`): drag an app onto another to make a folder, onto a folder to add it, onto the open folder's header to remove it, or hold it there (or on a folder) to move between the folder and the grid while dragging (`GridDragFolderDelay`); click or Enter opens a folder in place of the grid, Back, Esc or a click on empty space returns (a second Esc closes the grid), F2 renames; stored in `~/.config/vantage/app-folders.json` (`GridFoldersFile`), see `docs/decisions/0015-app-folders.md` and `docs/decisions/0044-folders-in-place.md`. See `docs/decisions/0008-grid-modes.md` and `docs/decisions/0020-grid-scroll-and-spread.md`. See `docs/decisions/0007-app-grid-uses-kicker-models.md`.

## KWin script
`script/` (id `vantage-script`) is linked by `scripts/install.sh`. Enable it with:
```
kwriteconfig6 --file kwinrc --group Plugins --key vantage-scriptEnabled true
qdbus6 org.kde.KWin /KWin reconfigure
```
A script can only read its own group, so `EmptyWorkspaceOverview` and `OneWindowPerApp` are mirrored in `[Script-vantage-script]` of `kwinrc` (see `docs/decisions/0003-script-config-group.md`):
```
kwriteconfig6 --file kwinrc --group Script-vantage-script --key OneWindowPerApp true
```
- **EmptyWorkspaceOverview** (default true): when the last normal window on the current desktop and output closes, calls `invokeShortcut VantageOverview`. The shortcut is a toggle, so closing the last window from inside an open overview closes it again.
- **OneWindowPerApp** (default false): when an app opens a new window and already has one (matched by desktop file name, else window class), the existing window is activated. The script cannot stop the app from creating the window and never closes it; the new window just ends up behind. Apps that set their identity late may not match.

## Super key
The Vantage Launcher (the pill-and-dots indicator, installed by `scripts/install.sh`) also provides `org.kde.plasma.launchermenu`, so it takes Kickoff's place: Plasma activates it for bare Super and Alt+F1, it calls `invokeShortcut VantageLauncherActivate` and the effect runs the Super flow: `SuperTapAction` with nothing open, `SuperDoubleAction` in the overview, `SuperInGridAction` in the grid. A click on the indicator still opens the overview; with Appearance set to `Button`, a click runs this same flow. Rollback: put Kickoff on the panel again. See `docs/decisions/0029-native-launcher-activation.md`. Other keys can still be set under System Settings > Shortcuts > "Show Overview (Vantage)".

See `AGENTS.md` for project traits and `docs/decisions/` for design calls.
