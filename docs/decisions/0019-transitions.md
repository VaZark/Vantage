# 0019: Configurable transitions

Status: accepted

## Context
Opening and closing the overview, the application grid and workspace switching all had hardcoded animations (one `progress` value, a few fixed durations). V-Shell and COSMIC let the user choose the style and speed. Vantage should too, without every layout hardcoding its own animation (other branches add the dock, boxes, search view and folders concurrently).

## Decision
- `Transitions.js` (pure data and maths) holds the per-style, per-element spec. `Transitions.qml` is one instance, `effect.transitions`, that combines it with `effect.progress` and the config. Layouts ask "what is my opacity / offset / scale now" (`opacity("strip")`, `scale("search")`, `transform: TransitionSlide { element: "strip"; edge: ...; distance: ... }`) and never hardcode an animation.
- One master progress (`effect.progress`, eased by `TransitionEasing`, `TransitionMs`) drives everything; stagger is a per-element delay inside that progress, so closing is the exact reverse of opening (elements that start last leave first). `effect.gridMix` (0 overview, 1 app grid, `AppGridTransitionMs`) cross-fades overview and grid; it only animates while the effect is open, and the grid element uses `min(progress, gridMix)`.
- Keys: `Transition` gains `Gnome` (new default) and `Cosmic`, appended after `None` so the stored indices of Fade (0), Zoom (1), Slide (2) and None (3) keep their meaning (a kwinrc that stores an integer index keeps its meaning; the tweaks UI writes choice names, which were not re-tested here). New: `TransitionEasing`, `TransitionStagger`, `AppGridTransitionMs` (0 = follow `TransitionMs`), `WorkspaceSwitchTransition`, `WorkspaceSwitchMs`. Existing installs that stored `Transition=Zoom` keep Zoom; only unset installs get Gnome.
- Rapid toggling: `activate()` and `openGrid()` no longer ignore calls during a close. They stop `deactivateTimer` first and reverse from the current progress. The close timer is `max(TransitionMs, AppGridMs) + 30` ms. Verified with scripted open/close/open within 50 ms (final state matches the last command).
- Workspace switch: `Transitions.qml` exposes `switchDirection` (+1 / -1, wrap-aware), `switchT` (0 to 1 over `WorkspaceSwitchMs`), `switchOffset(size)` and `switchOpacity`. The shared window grid slides/fades in from the direction of travel (incoming content only; there is no snapshot of the outgoing workspace). The boxes carousel uses `WorkspaceSwitchMs` for its slide (Fade and None mean it snaps). The wallpaper cross-fade also uses it.
- Search view cross-fade uses `transitions.searchFadeMs` (0.8 x `TransitionMs`).

## Window zoom start positions (bug fix)
`WindowHeapDelegate` places each window at `lerp(naturalX, slotX, partialActivationFactor)` in the heap's own layout space, with the natural position measured from the screen origin. Our heap sits below the search bar and strip, so windows started displaced by that offset and seemed to grow only downward. `WindowGrid` now measures its origin on screen and translates itself by `-origin * (1 - zoom)`, which makes the path a straight line from the real window to its slot. Heap relayout animation is switched off while the overview is opening or closing (the transition drives the windows, and they fly back on close); the workspace boxes carousel stops clipping during that time. Windows in non-current boxes are scaled by the box, so their start is approximate.

## What each style does per element
| Element | Gnome (default) | Cosmic | Fade | Zoom | Slide | None |
|---|---|---|---|---|---|---|
| Backdrop (blur, dim) | fades in | fades in | fades in | fades in | fades in | instant |
| Windows | fly from real place to grid (no fade) | fade in, scale 0.94 to 1 | fade in with content | fly from real place, content fades | slide in with content | instant |
| Workspace strip | slides in from the Placement edge, fades | fades (small delay) | fades with content | fades with content | slides with content | instant |
| Workspace dots | fade (delay 0.15) | fade (delay 0.1) | with content | with content | with content | instant |
| Search bar | fades (delay 0.2) | fades, scale 0.96 | with content | with content | with content | instant |
| Overview dock | slides in from its edge, fades (delay 0.1) | fades, half slide | fades | fades | fades | instant |
| App grid open/close | fade, slide up 8 %, scale 0.97 to 1 | fade, scale 0.94 | fade | fade, scale 0.8 to 1 | fade, slide up 20 % | instant |
| Workspace switch | per `WorkspaceSwitchTransition` (Slide / Fade / None), independent of style | | | | | |
Stagger (`TransitionStagger`) only adds the per-element delays shown. "With content" means the whole overview body fades (and for Slide moves 20 % from the Placement edge) as one piece.

## Not done
- Micro-animations (workspace dots pill, paged-grid dots, folder popup, result rows) keep their fixed short durations; they are UI feedback, not transitions.
- No outgoing snapshot for workspace switch on the shared grid.
- No touch or gesture driven progress (`gestureInProgress` stays false).

## Slightly slower (2026-11-27)
`TransitionMs` 250 -> 300 and `WorkspaceSwitchMs` 200 -> 240 by request ("a teensy bit slower"). Reference points: GNOME Shell's overview animates for 250 ms (from memory of `ANIMATION_TIME` in overview.js, not re-read today) and V-Shell's `animation-speed-factor` defaults to 100 (read from its schema), i.e. GNOME's speed with a multiplier; our defaults are now about 20 % slower than GNOME's. Not judged by eye live: the user asked for a small change and can use the two keys to tune.
