# 0033: Swipe gestures use KWin's SwipeGestureHandler, without live progress

Status: accepted

## Context
Issue #2 item 7. Tier 1 first (ADR 0001): KWin's QML module has `SwipeGestureHandler` (checked in `libkwin.so.6.8.3`: properties `direction`, `fingerCount`, `deviceType`, `progress`, signals `activated`, `cancelled`).

## Decision
`GestureFingers` (0 = off, default) and `GestureTouchscreen` create handlers in `main.qml`: up opens the overview, then the grid; down goes back. The step runs when KWin reports the gesture as activated. The overview does not follow the fingers (no `progress` binding): the effect's open animation is time-based, and tying it to a finger needs the open/close state split that the effect does not have. That is a later step, not a KWin patch.

## Not verified
No touchpad here: whether the handlers fire from an effect that is not yet active, and whether they conflict with KWin's built-in gestures, is unchecked. Default is off for that reason. Property names come from the library's metadata strings, not from running it.
