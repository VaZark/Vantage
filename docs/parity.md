# Parity matrix: GNOME, V-Shell and COSMIC vs Vantage

> A snapshot, not kept current. Much has changed since (for one, `Layout` and `Placement` are gone, see decision 0041). For what Vantage does today, see [FEATURES.md](../FEATURES.md).

Goal: "the full COSMIC and GNOME + V-Shell experience" on KDE Plasma 6.8 / KWin. This page lists what each source offers, what Vantage has today (read from `main` at commit 07174b7, not from the README alone), which KDE part to reuse, and what to build next.

Legend. **Status**: done / partial / missing (checked against `effect/contents/config/main.xml`, `effect/contents/ui/*`, `script/contents/code/main.js`, `scripts/`). **Diff**: S = under a day, M = a few days, L = a week or more or a new component. **Pri**: P0 = defines the feel, P1 = clearly noticeable, P2 = polish.

Source tags: **V** = V-Shell (Vertical Workspaces), **C** = COSMIC, **G** = stock GNOME Shell.

## 0. How reliable is this page

Read and quoted from primary sources (fetched in this session):
- V-Shell README (feature list, hotkeys, hot corner, search, app grid) and the full GSettings key list of `schemas/org.gnome.shell.extensions.vertical-workspaces.gschema.xml`. The schema has no descriptions, and the enum values behind each integer key were not read, so V-Shell rows describe the option by its key name and say "enum values not verified". Exact option labels in V-Shell's Settings window were not read (`lib/optionsFactory.js` was only identified, not parsed).
- COSMIC: `cosmic-comp-config` (`WorkspaceConfig`, tiling, focus, activation policy), `cosmic-panel-config` (`CosmicPanelConfig`), `cosmic-workspaces-epoch/src/main.rs`, `cosmic-app-library/src/app.rs`, the `pop-os/launcher` README, and the cosmic-launcher README (which says almost nothing).
- GNOME: the GNOME Help pages "Activities overview" and "Workspaces".

Not verified, stated from memory or inferred, and marked "(unverified)" below: cosmic-workspaces `view.rs` (exact sidebar geometry, thumbnail sizes), COSMIC hot corners (none found; likely absent), cosmic-launcher UI details, stock GNOME touchpad gesture finger counts, GNOME Super+A and Alt+Tab behaviour, and the exact signal API of KWin's `SwipeGestureHandler`. Nothing here was run against a live Plasma session; KWin building blocks were only checked for existence (type names in `libkwin.so.6`, `kwin_wayland` and `kickerplugin`, 6.8.3).

## 1. Overview layout and workspace strip

| Feature | Source | Vantage today | KDE / KWin building block | Diff | Pri |
|---|---|---|---|---|---|
| Overview layout variants (windows + strip, windows only, vertical strip) | V `overview-mode`, C | done: `Layout` = Gnome / Cosmic / Side | `SceneEffect` + `WindowHeap` | S | P0 |
| Strip position top/bottom/left/right | V `ws-thumbnails-position`, C sidebar | partial: `Placement` (Gnome: all four; Side: left or right only) | same | S | P1 |
| Strip on/off | V (thumbnails position "off" is one of the V choices, unverified) | done: `ShowWorkspaces` | | S | P1 |
| Strip thumbnail scale / full-size thumbnails | V `ws-thumbnail-scale`, `ws-thumbnails-full`, `ws-preview-scale` | done: `WorkspaceThumbnailScale` (0 hides, percent of shorter side); full-size thumbnails not done | `Kirigami.Units`, existing `WorkspaceStrip.qml` | S | P1 |
| Different thumbnail scale in app grid / search view | V `ws-thumbnail-scale-appgrid`, `-search` | missing (strip is hidden in grid mode) | | S | P2 |
| Thumbnail spacing, preview background, corner radius | V `ws-max-spacing`, `show-ws-preview-bg`, `ws-preview-bg-radius` | done: `WorkspaceBackground`, `WorkspaceThumbnailSpacing`, `WorkspaceThumbnailRadius` | `Kirigami.ShadowedTexture` (already used) | S | P2 |
| Mini windows in thumbnails | V (window previews in thumbnails), G | done: `MiniWindows` | `WindowThumbnail` | S | P1 |
| Workspace labels (number / name), on hover only | V `show-wst-labels`, `show-wst-labels-on-hover`; C `show_workspace_number`, `show_workspace_name` | done: `WorkspaceThumbnailLabels` (None / Number / Name, always visible, not hover-only) | `VirtualDesktop.name`, `.x11DesktopNumber` | S | P1 |
| Close-all-windows button on thumbnail (double-click guard) | V `close-ws-button-mode` | missing | `Window.closeWindow()` over `WindowFilterModel` | S | P2 |
| Click thumbnail = switch; click current = close | G, V, C | done | `Workspace.currentDesktop` | S | P0 |
| Drop window on thumbnail to move it | G, V, C | done (`DropArea` in `WorkspaceTile.qml`) | `Window.desktops` | S | P0 |
| Drop window on the empty "new workspace" slot | G (verified), V | missing | `VirtualDesktopManager.createDesktop` (KWin D-Bus / script API) | M | P0 |
| Drag a workspace thumbnail to reorder | C (`MoveWorkspaceBefore`), V (`Shift+PageUp/Down`) | missing | KWin script API has create/remove, no move found (unverified) | L | P2 |
| Different layout or strip on secondary monitors | V `secondary-ws-thumbnails-position`, `secondary-ws-preview-scale`, `secondary-ws-thumbnail-scale` | missing: every output gets the same `ScreenView` | `SceneView.screen` (`ScreenView.qml` already per output) | M | P1 |
| Strip orientation vs workspace grid (vertical or horizontal workspaces) | C `workspace_layout` Vertical/Horizontal, V vertical-first | partial: strip direction follows `Placement`, but PageUp/Down and wheel always step through `Workspace.desktops` in list order | KWin desktop grid rows setting (`kwinrc [Desktops] Rows`) | S | P1 |
| Workspace names / pinned workspaces | C `PinnedWorkspace`, "named workspaces" on COSMIC roadmap | missing | `VirtualDesktop.name`; pinned has no KWin concept (emulate in script) | M | P2 |
| Per-output workspaces | C `workspace_mode` = OutputBound (default) | missing, see section 11 | none | L | P2 |

## 2. Workspace behaviour (dynamic workspaces, switching, popup)

| Feature | Source | Vantage today | Building block | Diff | Pri |
|---|---|---|---|---|---|
| Dynamic workspaces: always one empty workspace at the end, empty ones vanish | G (verified: "a new empty workspace appears when you use the last one"), C "Dynamic" (default), V `ws-switcher-ignore-last` | missing | KWin script API `workspace.createDesktop(position, name)` / `removeDesktop(desktop)` (symbols present in 6.8.3), `windowAdded/Removed`, `desktopsChanged` | M | P0 |
| Fixed workspace count option | C "Fixed" | done by default (KWin native, System Settings) | | S | P2 |
| Wrap-around when switching | C `workspace_wraparound` (default true), V `ws-switcher-wraparound` | partial: `switchDesktop()` always wraps, not configurable | | S | P2 |
| Workspace switcher popup (position, mode) | V `ws-sw-popup-h-position`, `-v-position`, `-mode`, `ws-switcher-mode`, `show-ws-switcher-bg` | missing | KWin's own desktop-change OSD (Plasma "Desktop Change OSD" effect) can be left on; own popup = small QML window in the effect | S | P2 |
| Workspace switch animation (style, speed) | V `workspace-animation`, `workspace-switcher-animation`, `animation-speed-factor` | missing: switch animation is KWin's Slide effect | KWin "Slide" / "Desktop Grid" effect settings | S | P2 |
| Mouse-wheel over overview switches workspace | G, C (200 ms rate limit), V (`Shift+scroll` reorders) | partial: wheel works for mouse only, no rate limit, no touchpad scroll | `WheelHandler` | S | P1 |
| Super+Arrows / Ctrl+Alt+Arrows workspace keys | G, V | partial: PageUp/PageDown in overview only; global switching is KWin's own shortcuts | KWin "Switch to Desktop" shortcuts | S | P1 |
| Touchpad gestures (swipe to open overview, horizontal swipe to change workspace) | G (finger counts unverified), V `swipe-tracker-module` | missing (`gestureInProgress` is a stub in `main.qml`) | `SwipeGestureHandler`, `PinchGestureHandler` exist in KWin's QML module (6.8.3). Progress signal API not verified | M | P0 |
| Overview when the last window closes | none of the sources verified; Vantage extra | done: `EmptyWorkspaceOverview` (script) | `workspace.windowRemoved` | S | n/a |
| Move window to adjacent workspace with Shift+Arrow, new workspace with Ctrl+Shift+Arrow | V hotkeys table (verified) | missing | `Window.desktops`, `createDesktop` | S | P1 |
| Move window to next monitor (Shift+Enter, Super+Shift+Arrow) | V hotkeys | missing | `workspace.sendClientToScreen` / `Window.output` | S | P2 |

## 3. Window previews in the overview

| Feature | Source | Vantage today | Building block | Diff | Pri |
|---|---|---|---|---|---|
| Live window grid, hover, click to activate, drag | G, V, C | done (KWin `WindowHeap`, ADR 0004) | `WindowHeap`, `WindowHeapDelegate` | S | P0 |
| Window icon size, title position, close button visibility | V `win-preview-icon-size`, `win-title-position`, `win-preview-close-button`, `win-preview-height-compensation` | missing: these are inherited from KWin's delegate and have no keys. Whether the delegate exposes them was not checked | `WindowHeapDelegate` properties, or a fork of the delegate | M | P1 |
| Secondary / middle mouse button action on previews | V `win-preview-sec-mouse-btn-action`, `-mid-` | missing | `TapHandler` per delegate | S | P2 |
| Window order (MRU, stable, by workspace) | V `overview-sort-windows` | missing: heap uses stacking order from `WindowModel` | `WindowFilterModel` sort role | S | P2 |
| Which window is pre-selected | V `overview-select-window`, `always-activate-selected-window` | missing | `WindowHeap.currentIndex` | S | P2 |
| Tab / Shift+Tab to cycle windows, Del to close selected | V hotkeys (verified) | partial: arrows and Enter come from `WindowHeap`; Tab and Del not verified | `Keys.onPressed` in `ScreenView.qml` | S | P1 |
| Click empty space closes overview | V `click-empty-close`, G | done, not configurable (`TapHandler` on the backdrop) | | S | P2 |
| Esc behaviour | V `overview-esc-behavior` | partial: Esc clears search then closes, fixed | | S | P2 |
| Window attention handling (focus window that asks for attention) | V `window-attention-mode` | missing; use KWin's own focus-stealing prevention | KWin "Focus stealing prevention" / window rules | S | P2 |
| New window opens: close overview | C (verified: overview closes when a window appears) | missing | `workspace.windowAdded` in script | S | P2 |
| Focus-or-raise instead of second window | V `new-window-focus-fix` (loosely) | done: `OneWindowPerApp` (script, limits in README) | | S | P1 |

## 4. App grid

| Feature | Source | Vantage today | Building block | Diff | Pri |
|---|---|---|---|---|---|
| Grid of all apps, type to filter, Enter launches | G, V, C | done (`AppGrid.qml`, Kicker `AppsModel`, ADR 0007) | `org.kde.plasma.private.kicker` | S | P0 |
| Favorites first | G | done: `GridShowFavoritesFirst` (untested with real data, ADR 0007) | `KAStatsFavoritesModel` | S | P1 |
| Columns | V `app-grid-columns`, C (7 fixed) | done: `GridColumns` | | S | P1 |
| Rows, icon size, spacing, name display, orientation | V `app-grid-rows`, `-icon-size`, `-spacing`, `-names`, `-orientation` | missing | | S | P1 |
| Pages with indicators and arrows, remember last page | V `app-grid-show-page-indicators`, `-arrows`, `-remember-page`, `-incomplete-pages`, page width and height scale; G | missing: continuous scroll, no pages | QtQuick.Controls `SwipeView` + `PageIndicator` | M | P1 |
| Folders (create, rename, delete, drag in and out) | G, V `app-grid-folder-*`, C groups (`StartNewGroup`, `ReorderGroup`, `FinishDndOffer`) | done: `GridFolders`, JSON in `~/.config/vantage/app-folders.json` (ADR 0015); drag in/out, rename, dissolve at one app. Mouse drag tested offscreen only | Kicker `DragHelper`; store folders in a Vantage json or kwinrc key | L | P1 |
| Active icons in folder preview (up to 9) | V (verified in README) | done: 3x3 up to 9 apps, static icons (GNOME itself draws 2x2 of four) | | M | P2 |
| Sort order (alphabetical, usage, none) | V `app-grid-order`, `app-folder-order`, G | partial: A-Z with favorites first | `AppsModel.sorted`, `RecentUsageModel` | S | P2 |
| Right-click menu (desktop actions, pin to dock, run on discrete GPU, remove from group) | C (verified: `OpenContextMenu`, `PinToAppTray`, per-GPU entries), G | missing | Kicker model `actions`, `trigger(row, actionId)`; pin = `KAStatsFavoritesModel` or Task Manager launchers | M | P1 |
| Apps from several sources tagged (Flatpak, Snap) | C `AppSource`, V `app-grid-show-package-type` | missing | desktop-entry path heuristics | S | P2 |
| Folder drop onto workspace thumbnail opens all its apps there | V (verified) | missing | `DropArea` on `WorkspaceTile` | M | P2 |
| Shift+activate moves all of an app's windows to the current workspace | V (verified) | missing | `workspace.windowList()` + `Window.desktops` | M | P2 |
| Vim-style keys in grid | C (Ctrl+N/P/J/K) | missing | `Keys.onPressed` in `AppGrid.qml` | S | P2 |
| Center the grid, background blur and brightness | V `center-app-grid`, `app-grid-bg-blur-sigma`, `app-grid-bg-brightness` | partial: shares the overview backdrop (blur radius 64, dim 0.7 fixed) | `FastBlur` | S | P2 |
| App grid open animation | V `app-grid-animation` | partial: uses `Transition` | | S | P2 |

## 5. Dash / dock / panel

| Feature | Source | Vantage today | Building block | Diff | Pri |
|---|---|---|---|---|---|
| Dock at screen edge with favorites and running apps | G, V, C (`cosmic-panel` dock) | done by delegation: native Plasma panel, `DockEdge`, `DockSize`, `MenuButton`, `ShowFavorites` via `scripts/apply-dock.sh` (ADR 0005). Write path not run live | Plasma panel, `icontasks`, `plasmashell evaluateScript` | S | P0 |
| Dash visible and usable inside the overview | G, V, C | partial: `ShowDock` draws `DockMirror` thumbnails of the panel windows. They are not clickable | `WindowThumbnail`; clickable dash needs own model: `org.kde.taskmanager` `TasksModel` | M | P0 |
| Show-apps button | G (verified), V `show-app-icon-position` | missing in overview (a launcher applet on the panel is not reachable because the mirror is dead) | `effect.openGrid()` | S | P0 |
| Dash position and offset | V `dash-position`, `dash-position-adjust`, `center-dash-to-ws` | partial: `DockEdge` moves the real panel | | S | P1 |
| Icon size (max, auto) | V `dash-max-icon-size`, C `size` (XS to XL, Custom) | partial: `DockSize` | | S | P1 |
| Dash background opacity, colour, radius, GNOME 3 style | V `dash-bg-*`; C `opacity`, `background`, `border_radius_override` | missing | Plasma panel opacity and floating are panel settings; `--floating` flag exists | S | P2 |
| Running indicator style | V `running-dot-style` | missing: set by Plasma Task Manager style | Task Manager indicator settings | S | P2 |
| Click behaviour (show windows before activating, scroll action on icon, Ctrl+click new window, middle click) | V `dash-show-windows-before-activation`, `dash-icon-scroll`; G (verified: click activates or raises, Ctrl+click new window) | missing: Plasma Task Manager has its own click and scroll actions, not controllable from Vantage keys | Task Manager config keys (`middleClickAction`, `wheelEnabled`, `groupedTaskVisualization`) | S | P1 |
| Isolate workspaces (dash shows only current workspace apps) | V `dash-isolate-workspaces` | missing | Task Manager `showOnlyCurrentDesktop` | S | P2 |
| App menu entries (Force Quit, Close windows on workspace, Move to workspace) | V `app-menu-*` | missing | Task Manager context menu is Plasma's | M | P2 |
| Panel autohide, exclusive zone, margin, expand to edges | C `autohide`, `exclusive_zone`, `margin`, `expand_to_edges` | missing from Vantage keys; Plasma panels have autohide / floating natively | Plasma panel `hiding`, `floating` | S | P1 |
| Panel visibility in overview (hide, show, reveal when autohidden) | V `panel-visibility`, `panel-position`, `panel-overview-style` | partial: `ShowDock` on/off; an autohidden panel stays hidden (not checked live) | | M | P2 |

## 6. Search and launcher

| Feature | Source | Vantage today | Building block | Diff | Pri |
|---|---|---|---|---|---|
| Type-to-search in overview (dedicated search view replacing the overview body) | G (verified), V, C `action_on_typing` | done (`SearchView.qml`, `ShowSearch`, `SearchMode`; 0017) | Milou `ResultsView`, KRunner | S | P0 |
| Action on typing from the workspace view: none / open launcher / open app library | C `action_on_typing` (verified) | missing as a choice; typing always filters windows then KRunner | `openGrid()`, KRunner | S | P1 |
| Centred launcher popup without overview (cosmic-launcher) | C | missing; `SuperTapAction` allows Overview / Grid / None only | KRunner `org.kde.krunner /App display` over D-Bus | S | P1 |
| Windows included in results, and their order | V `search-windows-enable`, `search-windows-order` | done: `SearchIncludeWindows`; windows are the last group in the search view (`SearchView.qml`, 0017) | KRunner "windows" runner, `WindowFilterModel.filter` | S | P1 |
| Max rows, width, icon size of results | V `search-max-results-rows`, `search-width-scale`, `search-icon-size` | partial: `SearchMaxResults` done; width scales with screen height, icon size fixed | `Milou.ResultsView` | S | P1 |
| Fuzzy search | V `search-fuzzy` | missing; KRunner does its own matching | KRunner | S | P2 |
| Settings panels in results | V `search-include-settings`, G | likely done through KRunner's "kcm" runner if enabled (not checked) | KRunner | S | P2 |
| System functions with `..` prefix (log out etc.) | V (verified in README) | partial: KRunner session/power runners answer "logout" and the like (not checked) | KRunner | S | P2 |
| Calculator, files, web, terminal, scripts | C pop-launcher plugins (calc, files, find, terminal, web, scripts, recent) | partial: KRunner has equivalents (calculator, baloo files, web shortcuts, shell, recent documents). User scripts: no direct equivalent | KRunner plugins | S | P2 |
| Extensions / window search provider hotkeys (`Space`, `Ctrl+Space`) | V (verified) | missing | | S | P2 |
| Search background brightness / style | V `search-bg-brightness`, `search-results-bg-style` | missing | | S | P2 |

## 7. Super key, hot corner, startup

| Feature | Source | Vantage today | Building block | Diff | Pri |
|---|---|---|---|---|---|
| Super tap opens overview; second Super opens app grid | G, V `overlay-key-primary`, `overlay-key-secondary`, C | done: `SuperTapAction`, `SuperDoubleAction`; through the Vantage Launcher applet (ADR 0029) | `ShortcutHandler "Meta"`, kglobalaccel | S | P0 |
| Hot corner (position, fullscreen, delay, ripple) | G (verified: top-left), V `hot-corner-action`, `-position`, `-fullscreen`, `-ripples`; "Follow Dash" and hot edge (verified) | missing | `ScreenEdgeHandler` in KWin's QML module (type present in 6.8.3). KWin's own "Screen Edges" settings can already trigger an effect's shortcut | S | P0 |
| COSMIC hot corner | C | none found in sources read; assume absent (unverified) | | | n/a |
| Startup state (desktop, overview, app grid) | V `startup-state` | missing: effect starts closed | `Component.onCompleted` in `main.qml` | S | P1 |
| Super+Tab (cycle non-empty workspaces), Alt+Tab (monitors), Ctrl+Tab (focus dash) in overview | V hotkeys | missing | `Keys` in `ScreenView.qml` | S | P2 |
| Shortcuts exposed as global shortcuts | G, C | done: `VantageOverview` (Meta+Shift+G), `VantageOverviewOpen`, `VantageGrid`, `VantageGridOpen`, `VantageLauncherActivate` | | S | n/a |

## 8. Animation and appearance

| Feature | Source | Vantage today | Building block | Diff | Pri |
|---|---|---|---|---|---|
| Transition style and time | V `animation-speed-factor`, `smooth-overview-animation`, `search-view-animation` | done: `Transition` (Gnome, Cosmic, Fade, Zoom, Slide, None), `TransitionMs`, `TransitionEasing`, `TransitionStagger`, `AppGridTransitionMs`, `WorkspaceSwitchTransition`, `WorkspaceSwitchMs`; per-element, close mirrors open (ADR 0019) | `WindowHeap.partialActivationFactor` | S | P1 |
| Overview backdrop (wallpaper blur, brightness, none) | V `show-overview-background`, `overview-bg-blur-sigma`, `overview-bg-brightness`; C blurred workspace background | partial: `WorkspaceBackground`; blur radius and dim fixed | `DesktopBackground`, `FastBlur` | S | P2 |
| Highlight style of selected item | V `highlighting-style` | missing | | S | P2 |
| Profiles (four presets, save/load) | V `profile-data-*` | missing | the applet's Configure dialog could load presets (ADR 0037) | M | P2 |
| Settings UI | V Settings window, C Settings | partial: schema-driven pages in the applet's Configure dialog and in Desktop Effects | | M | P1 |

## 9. COSMIC-only desktop features

| Feature | Source | Vantage today | Building block | Diff | Pri |
|---|---|---|---|---|---|
| Auto-tiling, per-workspace tiling | C `autotile`, `autotile_behavior` | missing | KWin has custom tiles (Meta+T) but no auto-tiler. Third-party KWin scripts exist (unverified) | L | P2 |
| Active window hint | C `active_hint` | missing | Window decoration / KWin "Window border" effects: nothing equivalent found | L | P2 |
| Focus follows cursor, delay | C `focus_follows_cursor`, `_delay` | out of scope; native | `kwinrc [Windows] FocusPolicy` (this machine: unset) | S | n/a |
| Activation policy (focus / urgent) | C `activation_policy` | out of scope; native | KWin focus stealing prevention | S | n/a |
| Edge snap threshold | C `edge_snap_threshold` | out of scope; native | KWin "Electric borders" / snap zones | S | n/a |
| App library groups synced to dock | C | missing, see section 4 | | L | P1 |

## 10. Source URLs

- V-Shell: https://github.com/G-dH/vertical-workspaces , key list: https://raw.githubusercontent.com/G-dH/vertical-workspaces/main/schemas/org.gnome.shell.extensions.vertical-workspaces.gschema.xml , options UI: https://github.com/G-dH/vertical-workspaces/tree/main/lib
- COSMIC workspaces: https://github.com/pop-os/cosmic-workspaces-epoch (source `src/main.rs`)
- COSMIC launcher: https://github.com/pop-os/cosmic-launcher , https://github.com/pop-os/launcher
- COSMIC app library: https://github.com/pop-os/cosmic-app-library (source `src/app.rs`)
- COSMIC compositor and panel config: https://github.com/pop-os/cosmic-comp (`cosmic-comp-config/src/lib.rs`, `workspace.rs`), https://github.com/pop-os/cosmic-panel (`cosmic-panel-config/src/panel_config.rs`)
- COSMIC settings summary (secondary source): https://system76.com/blog/post/cosmic-1-0-8-released , https://github.com/pop-os/cosmic-epoch/issues/53
- GNOME Help: https://help.gnome.org/users/gnome-help/stable/shell-introduction.html , https://help.gnome.org/users/gnome-help/stable/shell-workspaces.html

## 11. Roadmap: top 12 missing items

Ordered by how much each improves the end-to-end feel. Each needs a new key in `effect/contents/config/main.xml` and a README row (skill `vantage-config-keys`); keys read by the script also go in `script/contents/config/main.xml` (ADR 0003). "Touches" lists the files an implementer will change.

1. **Clickable dash and show-apps button in the overview (M, P0).** Replace the dead `DockMirror` with an optional in-overview dash built from `org.kde.taskmanager` `TasksModel` (favorites + running), icon click activates, Ctrl+click opens new window, last button calls `effect.openGrid()`. Keep the native panel as the persistent dock; this is an overview-only strip, so write ADR 0010 amending 0005. New keys: `DashInOverview`, `DashShowAppsButton`. Touches `effect/contents/ui/Dash.qml` (new), `ScreenView.qml`, `DockMirror.qml`, `main.xml`, `README.md`, `docs/decisions/`.
2. **Dynamic workspaces (M, P0).** In the KWin script, on `windowAdded`, `windowRemoved` and `desktopsChanged`, keep exactly one empty desktop at the end and remove other empty ones with `workspace.createDesktop` / `removeDesktop`; never remove the current desktop. Add the drop-on-empty-slot behaviour in `WorkspaceStrip.qml` (an extra "+" tile that calls the same create). Key `DynamicWorkspaces` (mirror in script schema). Touches `script/contents/code/main.js`, `script/contents/config/main.xml`, `WorkspaceStrip.qml`, `main.xml`, `README.md`.
3. **Hot corner (S, P0).** Add a `ScreenEdgeHandler` per corner in `main.qml` enabled by `HotCorner` (Off, TopLeft, TopRight, BottomLeft, BottomRight, FollowDock) with `HotCornerDelayMs`, calling `effect.activate()`. Fall back to documenting KWin's Screen Edges setting if the handler cannot be instantiated from a third-party effect (unverified). Touches `main.qml`, `constants.js`, `main.xml`, `README.md`.
4. **Touchpad gestures (M, P0).** Use `SwipeGestureHandler` (3 or 4 fingers per `GestureFingers`) in `main.qml`: up opens the overview, left/right in the overview calls `switchDesktop`; drive `progress` from the gesture delta through the existing `gestureInProgress` stub if the handler reports progress. Needs a spike first because the API shape is unverified. Touches `main.qml`, `ScreenView.qml`, `main.xml`, `README.md`, a decision doc.
5. **Workspace strip options (S, P1).** Add `WorkspaceScale` (percent of the current tile thickness), `WorkspaceLabels` (None, Number, Name, Hover) and `WorkspaceCloseButton` (Off, Click, DoubleClick). Scale multiplies `tileThickness` in `WorkspaceStrip.qml`; labels read `VirtualDesktop.name`; the close button closes every window from the tile's `WindowFilterModel`. Touches `WorkspaceStrip.qml`, `WorkspaceTile.qml`, `main.xml`, `README.md`.
6. **Launcher mode and action on typing (S, P1).** Add `Launcher` to the `SuperTapAction` / `SuperDoubleAction` choices (calls KRunner's `org.kde.krunner /App display` over D-Bus, from the KWin script via `callDBus` as `openOverview()` already does, or Kicker's `ProcessRunner`) and a new `TypingAction` (Search, Launcher, Grid) used when typing starts in a workspace view. Touches `main.qml`, `constants.js`, `OverviewBody.qml`, `main.xml`, `README.md`.
7. **Overview keyboard parity (S, P1).** In `ScreenView.qml` add Tab/Shift+Tab window cycling, Del close, Shift+Arrow move window to adjacent workspace, Ctrl+Shift+Arrow to a new one, Shift+Enter to the next output, Super+Tab to non-empty workspaces. One key `OverviewShortcuts` (bool) so it can be switched off. Touches `ScreenView.qml`, `WindowGrid.qml`, `main.xml`, `README.md`.
8. **App grid layout (M, P1).** Add `GridRows`, `GridIconSize`, `GridPaged` (bool), `GridShowLabels`. Paged mode swaps the scrolling `GridView` for a `SwipeView` of fixed-size pages with a page indicator; the same `AppsModel` rows feed both. Touches `AppGrid.qml`, `main.xml`, `README.md`.
9. **Behaviour toggles (S, P1).** Keys `ClickEmptyToClose`, `EscBehavior` (ClearThenClose, Close), `WorkspaceWrap`, `OverviewSortWindows` (Stacking, Recent), `StartupState` (Desktop, Overview, Grid). Each replaces a hard-coded line in `ScreenView.qml` or `main.qml` (`TapHandler` on the backdrop, `Keys.onEscapePressed`, `switchDesktop`, `Component.onCompleted`). Touches `ScreenView.qml`, `main.qml`, `WindowGrid.qml`, `main.xml`, `README.md`.
10. **Search options (S, P1).** Keys `SearchMaxWidth`, `SearchIncludeWindows`, `SearchWindowsFirst`. `SearchResults.qml` width and `OverviewBody.qml` `resultsLoader.active` read them so KRunner results and windows can be shown together instead of "only when no window matches". Touches `SearchResults.qml`, `OverviewBody.qml`, `main.xml`, `README.md`.
11. **App context menu, then folders (M then L, P1).** First a right-click menu in `AppGrid.qml` using the Kicker model's `actions` and `trigger(row, actionId)` (desktop actions, pin to favorites, run on other GPU if exposed); second, folders: done (`feat/app-folders`, ADR 0015: JSON in `~/.config/vantage/app-folders.json`, key `GridFolders`; drag uses Qt `DragHandler`/`DropArea`, not `DragHelper`). Touches `AppGrid.qml`, new `AppFolder.qml`, `main.xml`, `README.md`, a decision doc for storage.
12. **Secondary-monitor layout (M, P1).** In `ScreenView.qml` compare `targetScreen` with `Workspace.screens[0]` (or the primary output) and pick `SecondaryLayout` (Same, Cosmic, None) and `SecondaryShowWorkspaces`. Only the primary output shows the strip unless told otherwise, as in V-Shell. Touches `ScreenView.qml`, layouts, `constants.js`, `main.xml`, `README.md`.

Next after these: window preview icon/title options (needs a look at `WindowHeapDelegate` properties first), workspace reorder, profiles, grouping the new keys in `settings/groups.json`.

## 12. Impossible or hard on KWin / Wayland

| Item | Why |
|---|---|
| Per-output workspaces (COSMIC `OutputBound`) | KWin virtual desktops are global to all outputs. Emulating it means a KWin patch series (Tier 2 or beyond, AGENTS.md trait 2), not a script or effect. |
| Clickable native panel inside the overlay | The `SceneEffect` takes input on every output, so panel windows underneath get no clicks. The mirror is only pixels. The workable route is an own dash (roadmap item 1). |
| Autohidden panel revealed in the overview, V's `panel-overview-style` | The panel is a plasmashell window with its own hide logic; an effect cannot ask it to show. Needs a plasmashell script call (`evaluateScript`) and was not tested. |
| Reordering workspaces by drag (C), `Shift+PageUp/Down` (V) | The KWin script API has create and remove for desktops; a move call was not found in 6.8.3 (unverified). May need the C++ `VirtualDesktopManager`. |
| Auto-tiling and active-window hint (C) | KWin has custom tiles only; no auto-tiler or active hint in core. Third-party scripts only (unverified). |
| GNOME-style gesture tracking that follows fingers through the zoom | `SwipeGestureHandler` exists, but whether it reports continuous progress to QML was not verified. If not, the fallback is a discrete trigger, or a Tier 2 C++ effect using `EffectsHandler::registerTouchpadSwipeShortcut` (the symbol exists). |
| OSD and notification position (V `osd-position`, `notification-position`) | Owned by plasmashell. Notification position is a Plasma setting; OSD position was not found as an option (unverified). Not a Vantage job. |
| V-Shell Extension and window search providers, `Ctrl+Space` | GNOME Shell internals. KRunner covers windows; there is no extension runner. Out of scope. |
| Shift-activate "bring all windows of the app here" from the native dock | Works in the app grid and an own dash (script `Window.desktops`), not in the native Task Manager. |
| Running on the lock screen or login | KWin effects do not draw there. |
| Stable API for `org.kde.kwin.private.effects` and `org.kde.plasma.private.*` | No stability promise (ADR 0004, 0007). Every KWin or Plasma update can break the overview or the grid. Needs a smoke test per Plasma release. |
