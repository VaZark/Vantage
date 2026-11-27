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
