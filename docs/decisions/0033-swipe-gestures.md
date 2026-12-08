# 0033: Swipe gestures use KWin's SwipeGestureHandler and the overview follows the fingers

Status: accepted

## Context
Issue #2 item 7. Tier 1 first (ADR 0001): KWin's QML module has `SwipeGestureHandler` (checked in `libkwin.so.6.8.3`: properties `direction`, `fingerCount`, `deviceType`, `progress`, signals `activated`, `cancelled`).

## Decision
`GestureFingers` (0 = off, default) and `GestureTouchscreen` create handlers in `main.qml`: up opens the overview, then the grid; down goes back, then closes.

**Partial drag.** The handler's `progress` (0..1 along the swipe) drives the effect while the fingers are down. `dragKind` names the step (`open`, `close`, `grid`, `back`) and `dragProgress` its progress; `progress`, `overviewVal` and `gridMix` take their value from them with their `Behavior`s off, so windows, strip, search and grid follow the fingers (checked with a screenshot of a swipe held half way). When the fingers lift, `dragKind` clears and the same values animate on from where they are, to the committed or the cancelled state. This did not need the open/close state split this ADR first called for: the three values already existed, they just had no way to be set from outside.

**Commit on release.** KWin emits `activated` only once the swipe is complete (about 27 mm) and `cancelled` for anything shorter, even at 90 %. GNOME's swipe tracker (`swipeTracker.js`, read from the installed gnome-shell) snaps to the nearer end instead, with a flick-velocity override. `GestureCommitAt` (default 50) does the nearer-end part: a `cancelled` whose last `progress` is past it runs the step. The velocity override is not copied: the handler does not report velocity. GNOME also treats desktop, overview and grid as one axis a single long swipe can cross; here each swipe drives one step.

**Details that matter.** KWin also emits `cancelled` on the opposite direction's handler at the start of every swipe, so only the handler that owns the drag may cancel it. `progress` is not reset after a swipe, so a drag starts on the first non-zero value. A swipe that begins while the overview is still closing is not followed (it would jump to 0) and just opens on release. `hideWhenSettled` must not hide the effect during a drag.

## Checked on a laptop touchpad (Plasma 6.8, Wayland)
Run on a real touchpad (06CB:CE2D) and with a virtual one (`scripts/test-gestures.sh`, ADR 0035):
- The handlers fire from an effect that is not yet active: swipe up opens it, a second up opens the grid, down steps back, a second down closes.
- 3 fingers has no conflict: KWin only uses 3 fingers horizontally (desktop switching), and a horizontal 3-finger swipe does not trigger Vantage.
- A short swipe (a few millimetres) is ignored; KWin's threshold is roughly 25 mm of travel.
- 4 fingers conflicts with KWin's built-in Overview (4 fingers up) and Desktop Grid (down): both fire and the built-in Overview ends up on screen. Use 3, or turn the built-in effect off.
- Two loaded effects that register the same swipe cancel each other, so only one Vantage may be loaded.

## Not verified
Touchscreen swipes (`GestureTouchscreen`): the laptop has no touchscreen. Whether the app grid is really on screen after the second swipe is read from the effect's state while testing, not asserted by the script. Only the half-open overview was inspected visually; the grid and close drags use the same values but were not looked at mid-swipe. The default stays off: a user may already use these swipes.
