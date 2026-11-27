# 0008: Grid modes (Scroll, Pages) and cell geometry

Status: accepted

## Context
The first grid had uneven gaps, an oversized highlight and ran under the panel. The user also asked for a horizontal paged grid as an alternative to the scrolling one.

## Decision
- `GridMode` (Scroll | Pages, default Pages since 2026-11-27) selects `ScrollGrid.qml` or `PagedGrid.qml`, loaded into `AppGrid.qml`. Both share `AppCell.qml` and the geometry computed in `AppGrid.qml`; search, ordering, launch and focus handling are unchanged.
- Geometry: icon = `GridIconSize` (default 64) scaled by screen height / 1080 (clamped 0.75 to 2), shrunk if the columns would not fit. Cell = icon + two label lines + padding; cells are uniform and centred, so gutters are even. The highlight fills the cell minus a small gutter.
- Panels: `DockInsets.qml` reads the Dock windows of the output (same filter as `DockMirror`) and the grid body stays inside the remaining area. Zero unless `PanelInOverview` is `Overlay`.
- Pages: a horizontal snapping `ListView`, one page per `GridColumns x rows`; rows come from `GridRows`, or 0 = as many as fit. Dots below; drag/swipe, mouse wheel (debounced), dot click, PageUp/PageDown. Left/Right continue across pages, Up/Down stay in the page. A new search resets to page 1.
- Not done: wrap-around or endless page creation; "infinite" is covered by Scroll mode.

## Limits
- Touchpad swipe relies on Flickable's own handling; only keyboard and wheel were exercised live.
- Pointer-follows-selection is disabled while a page drag is in progress.
