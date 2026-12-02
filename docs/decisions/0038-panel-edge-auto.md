# 0038: "Top bar" becomes "the panel"; its edge can be Auto

Status: accepted

## Context
The overview keeps one Plasma panel on screen (`PanelInOverview`), chosen by an edge setting that
defaulted to Top and was called the top bar. A panel moved to a side edge disappeared from the
overview. COSMIC and Plasma both just say "panel", and the panel and the dock can sit on any edge.

## Decision
- Renames: `TopBarEdge` to `PanelEdge`, `TopBarHeight` to `PanelHeight`, `TopBarOpacity` to
  `PanelOpacity`, `PanelInOverview=TopBar` to `Panel`, `scripts/apply-topbar.sh` to
  `scripts/apply-panel.sh` (its state file `topbar-panel-id` to `panel-id`).
- `PanelEdge` gains `Auto` (first choice, new default): with exactly one panel on the output the
  overview keeps it wherever it is; with several, Auto means Top, as before. Panels that another panel
  covers are not counted, so two panels on the same spot are one. An explicit edge always wins.
- The effect decides this on its own from the panel windows it already sees. No applet or hidden
  setting is involved (a dedicated overview panel was tried and dropped, see the spike branch).

## Migration
`scripts/install.sh` moves values saved under the old names (and `PanelInOverview=TopBar`) to the new
ones on the next run; the state file is renamed the first time `apply-panel.sh` runs.
Custom presets that name `TopBar*` keys must be edited by hand.

## Consequences
- With several panels Auto still means the top edge; pick an explicit edge to keep another one.
- `apply-panel.sh` treats Auto as Top when it creates a panel; the other edges place it there.
