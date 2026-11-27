# 0020: Grid spread, orientation and scrolling everywhere

Status: accepted. Extends 0008 (grid modes) and 0017 (search view).

## Context
The grid was 6 fixed columns centred in about 900 px of a 1920 px screen. Scroll was vertical only and Pages horizontal only. Search results and the folder popup had no wheel speed control, scrollbar or page keys.

## Decision
- `GridColumns` 0 (new default) = auto: `columns = floor(bodyW / (GridIconSize * screenScale * 2.4))`, clamped 2..16, and the cell takes `bodyW / columns`, so the gutters are even and the grid spans the body. `bodyW` is still the output minus dock insets minus a 5 % margin per side (90 % max). Cells and icons scale with screen height (0.75..2). A value > 0 keeps the old fixed behaviour (cell capped at 2.4 icons). Existing configs with a saved number stay fixed.
- `GridOrientation` (Auto default = vertical for Scroll, horizontal for Pages; or Vertical, Horizontal) applies to both modes:
  - Scroll+Vertical: endless vertical list (as before).
  - Scroll+Horizontal: `GridView` with `FlowTopToBottom`; `rows` high (`GridRows` or auto from the body height), scrolls sideways. Up/Down stay in the column strip, Left/Right jump a column.
  - Pages+Horizontal: as before, dots below.
  - Pages+Vertical: vertical snapping `ListView`, dots in the right margin; arrows run on across pages.
  - Default is Auto so Pages stays horizontal (GNOME-style) and Scroll stays vertical; an earlier default of Vertical would have stacked Pages vertically (changed before release).
- Scrolling input, shared by the grid, the search view and the folder popup:
  - `WheelScroller.qml`: mouse wheel notches animate (160 ms), touchpad pixel deltas move the content directly, a vertical wheel drives horizontal views. `ScrollSpeed` (25-400 %) scales both; `ScrollNatural` (default false, there is no reliable way to read the system setting from the effect) flips the direction.
  - Pages: one page per notch, debounced (250 ms / speed); a touchpad accumulates 80 px / speed first. The wheel handler sits above the list because a vertical `ListView` otherwise swallows the wheel.
  - `OverlayScrollBar.qml`: slim, fades out when idle, click or drag the track. Grid Scroll modes, search and the folder popup use it.
  - Keyboard: selection changes scroll the minimum distance to show the cell (animated). Hover-driven selection does not scroll, so a cell under the pointer never fights the wheel. PageUp/PageDown move a view, Home/End the first/last cell (Home/End edit the text once a query is typed). Search: PageUp/PageDown move 10 results; the "N more" expanders are unchanged.
- The overview's window grid is `WindowHeap` and was not touched.

## Verification
- qmllint clean.
- An offscreen PySide6 harness (synthetic `QWheelEvent`, key events, 1920x1080, real Kicker model) covered all four mode/orientation combinations plus a fixed-columns case: auto columns fill the width (11 columns of 157 px in 1728 px), wheel up/down, touchpad, End/Home/PageDown, arrow walks keeping the selection visible, page wheel debounce, page keys. The folder popup with 77 apps (wheel, End, Home) and the SearchView with real KRunner results (wheel, arrows, PageDown, expanded groups) were driven the same way.
- Live in KWin (throwaway effect id, renamed shortcuts): the Scroll+Vertical grid renders with auto columns and the filter works.

## Not verified
- Real touchpad hardware and kinetic phases (only synthetic pixel deltas).
- Live keyboard/wheel runs in the real session (ydotool shares the keyboard with other agents' tests; one live run was abandoned after keystrokes reached another window).
- Dragging an app with the folder DragHandler versus flick-scroll in the same cell keeps its previous behaviour (drag-and-drop wins when folders are on).
