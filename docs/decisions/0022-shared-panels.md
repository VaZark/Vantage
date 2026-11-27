# 0022: Shared panels: dash and top bar

Status: accepted

## Context
The user wants a dash (Plasma panel, GNOME-dash-like) and a top bar that persist across the desktop, the overview and the app grid, with the look configurable per view, and the top bar to hold our workspace dots, a system tray and a digital clock at a smaller scale.

## Decisions
- Both are stock Plasma panels, created by scripts (never custom widgets): `scripts/apply-dock.sh --create-dock` for the dash (now sets the panel opacity from `DashOpacity`) and the new `scripts/apply-topbar.sh` for the top bar. Order follows KDE: the workspace indicator on the left, an expanding spacer, then system tray and digital clock at the right. Clicks, popups and shortcuts are Plasma's own. The top bar is 28 px (`TopBarHeight`), no floating, `TopBarOpacity` default Translucent (Plasma's panel opacity: adaptive, opaque or translucent; Plasma has no fully transparent mode).
- Persistence in the overview and grid: the effect covers the screen, so real panels cannot be shown by KWin; they are drawn as live thumbnails (`DockMirror`), which are not clickable. `PanelInOverview` gained `TopBar` (default): only a panel on the top edge is drawn; the desktop dash/panel stays hidden there because the effect's own, clickable dock (ShowOverviewDock / ShowGridDock with their per-view opacity, border and tint, ADR 0014 and the per-mode keys) takes its place. `Overlay` still mirrors every panel. `OverviewPanelOpacity` / `GridPanelOpacity` set how strong the mirrored panel is per view. The grid and overview keep clear of the mirrored panel (`DockInsets`).
- Fix found on the way: window thumbnails are now parented to the overview content item, so they hide and fade with it. Opening straight into the grid no longer flashes the windows, and the overview layout is not even built while the grid is fully in.

## Limits
- The mirrored top bar is not interactive in the overview (clock and tray popups need the desktop). A clickable replacement would need input forwarding that a QML effect does not have.
- The overview shows two workspace indicators (the top bar's and the overview's own dots).
- The user's existing bottom panel (tray, clock, task manager, pager) was left alone, so the desktop now has two trays and clocks until they remove or trim it; `apply-dock.sh --backup/--restore` and `apply-topbar.sh --remove` undo our changes.
- Verified live: top bar created (backup first), it shows in the overview and in the grid, the grid sits below it, and the real bottom panel stays hidden there. Not verified: Opaque/Adaptive on the live panel, a different top-bar height, other monitors.

## Follow-up (same day)
- The user's old bottom panel (id 94: task manager, tray, clock, pager) was removed after the dash panel (id 161, floating, same launchers, copied by `apply-dock.sh --create-dock`) and the top bar existed. Backups of the panel config are in `~/.local/state/gnomify/` (`plasma-org.kde.plasma.desktop-appletsrc.*`); `apply-dock.sh --restore` brings the old layout back.
- Top bar order is now: workspace dots, spacer, digital clock (calendar popup) centred, spacer, system tray.
- KWin's built-in Overview opens from the top-left screen edge by default (`overviewconfig.kcfg`: `BorderActivate` = ElectricTopLeft). Disabled by writing empty `BorderActivate` and `TouchBorderActivate` in `[Effect-overview]` of `kwinrc` (previous file: `~/.local/state/gnomify/kwinrc.before-hotcorner`). Checked only by moving the pointer into the corner and seeing no overview.
- Scrolling in the overview was handled by two handlers when the pointer was over the dots (the root mouse handler and the dots' own), plus the root one ignored touchpads. Now `ScreenView` has the single controller (mouse and touchpad, lockout of 250 ms / ScrollSpeed, ScrollNatural respected, off in the grid and search view), and the dots only handle clicks. Verified live with real wheel events: one notch is exactly one workspace step over the windows and over the dots, in both directions.

## Limits for the other elements
`ScreenView` now owns a `DockInsets` and derives `topReserve`/`bottomReserve`/`leftReserve`/`rightReserve` (the larger of the overview dock's reserve and the mirrored panel's inset). The overview layout and the search view are anchored inside them, so the strip, boxes, dots, search bar and windows start below the top bar. The app grid places its search field and body from its own insets (the search field used to sit at a fixed height and the insets were counted twice in the body offset). The workspace indicator applet got the same single-handler wheel logic with a 250 ms lockout as the overview. Verified live: overview and grid below the top bar. Not verified: the applet's wheel behaviour (plasmashell caches the applet QML; restart it to load the change), a bottom or side panel in the insets, other monitors.

## Dynamic workspaces (key `DynamicWorkspaces`, default on)
Implemented in the KWin script (`ensureDynamicWorkspaces`): exactly one empty workspace at the end, other empty ones removed, the current one never removed; windows on all desktops do not count; re-entrancy guarded because create/remove raise `desktopsChanged`. Fixed mode (`false`) leaves KWin's own count alone.
Verified live on the user's session (3 workspaces, windows on 1): loading the script with dynamic on removed the empty workspace 2 (3 -> 2). A test window moved to the last workspace made a new empty one appear (2 -> 3); closing it removed it again (3 -> 2). With dynamic off, the same move and close left the count at 2. Not verified: removing an empty workspace in the middle after you leave it, several monitors, the window move back path (my second test script failed to load).
The user's workspace count is now 2 (workspace 1 with windows plus the empty one at the end) instead of the fixed 3.

## The empty workspace, surfaced (like GNOME)
Plasma does not add workspaces by itself; our script does (above). The trailing empty workspace is now shown as such: `NewWorkspaceHint.qml` puts a "+" (and "New Workspace" in the big box) on it, in the workspace boxes and in the strip tiles. Switching to it or dropping a window on it makes the script add the next empty one. Verified live: the strip tile and the box of the empty last workspace show the "+" and the label. The identity check had to compare desktop ids; comparing the objects failed.
Gotcha found while testing: reloading a KWin script with `loadScript` under a name that was just unloaded can silently fail (id -1 / not running), so the live script session was not running the new code for a while. Load it under a fresh name, or log out and in (the enabled script loads from the repo path). The first "fixed mode" test script of mine also matched and moved the Konsole window running this session to the last workspace (its caption contained the test string); I moved it back to workspace 1.
