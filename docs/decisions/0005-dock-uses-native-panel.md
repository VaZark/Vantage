# 0005: The dock is the native Plasma panel, configured by a script

Status: accepted

## Context
`DockEdge`, `DockSize`, `MenuButton` and `ShowFavorites` need a dock. Writing one duplicates Plasma's panel, task manager and launcher (trait 1).

## Decision
- No dock code. `scripts/apply-dock.sh` reads the four keys from `[Effect-gnomify]` in `kwinrc` and applies them to the user's panel through plasmashell's scripting API (`org.kde.PlasmaShell.evaluateScript`).
- Mapping: DockEdge to `panel.location`; DockSize to `panel.height` (thickness `DockSize + 8`); MenuButton to removing or adding the launcher applet; ShowFavorites to the icontasks `launchers` list (emptied, original saved in `~/.local/state/gnomify/`).
- The dock panel is the one containing `org.kde.plasma.icontasks`, or `--panel ID`. The layout was inspected read-only first: one bottom panel with icontasks, a `kickerdash` launcher, a systray, clock and a third-party pager applet; the script leaves everything except those parts alone.
- Applying is explicit, never automatic: the panel is the user's live desktop. `--dry-run` shows the JS; `--backup` copies `plasma-org.kde.plasma.desktop-appletsrc`; `--restore` stops plasmashell, copies it back and restarts it, because plasmashell rewrites that file from memory.
- Floating is a flag, not a key: adding a key means editing `effect/contents/config/main.xml`, which is out of scope for this branch.

## Limits
- A re-added launcher goes to the end of the panel, not its old position.
- Thickness is only an approximation of icon size; Plasma may clamp it.
- Write path and restore were not run against a live panel when this was written.
