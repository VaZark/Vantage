# 0030: The overview dock shrinks its icons to fit the screen

Status: accepted

## Context
Issue #2 (item 1): with many pinned apps the dock ran past both screen edges. `OverviewDock.qml` sized itself as `itemCount * cell` with no upper bound.

## Decision
- `ScreenView.qml` passes the output size to the dock. The dock lowers its icon size from `DockSize` down to 16 px until the row (or column) fits inside the screen minus its margins. No new config key: `DockSize` stays the preferred size.
- Below 16 px the dock still overflows. Scrolling or paging the dock is not done.

## Not fixed yet
The report also says the dock lists every installed app. The cause is unconfirmed (see the plan for issue #2: favourites store seeded from Plasma defaults, or the panel `launchers=` fallback). Needs output from the reporter's system.

## Verified
`qmllint` is clean. Not run in a live KWin session.
