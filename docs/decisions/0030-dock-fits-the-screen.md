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

## Favourites source (follow-up)
The cause of "every app is a favourite" was not reproducible here. `DockFavoritesSource` (Auto / Favorites / Panel) was added: in Auto, a favourites list holding more than half of the installed apps (catalogue of at least 10) is treated as a wrongly seeded store and ignored in favour of the panel's pinned launchers. Favorites and Panel force one source. Unverified on the reporter's Fedora system.

## Icon limit (follow-up)
`DockMaxIcons` (0 = no limit) cuts the entry list after the pinned apps and running apps are merged, so pinned apps win. Icons still shrink to fit the screen below the limit.

## Scroll mode (follow-up)
`DockOverflow=Scroll` keeps `DockSize`, caps the dock at the screen length minus margins and puts the icons in a non-interactive `Flickable` moved one icon per wheel notch (a drag would fight the icon drag-to-unpin). No arrows or fade yet. Drop-to-reorder accounts for the scroll offset.
