# 0023: Views follow each other, they do not overlap

Status: accepted

## Problem
Switching between the overview, the app grid and the search results cross-faded them: for a moment both were half visible (ghosting), and with long transitions it was clearly wrong.

## Decision
- One view at a time. `Transitions.gridPhase()` and `overviewMix()` split the mix in two halves: going overview -> grid, the overview fades out during the first half and the grid fades in during the second; the way back is mirrored. The search view does the same against the overview body (`searchOut` / `searchIn`).
- `GridAnimation` (default FadeDown): the grid fades in while moving down 8 % of its height. Other choices: FadeUp, Scale, Fade, and FollowStyle (the transition style decides, as before). V-Shell's schema has an `app-grid-animation` key with numeric values (default 4) whose meaning I could not read from the schema, so the names here are ours.

## Verified live
- Slow (AppGridTransitionMs 6000): overview fully visible, then a frame with only the faint grid and no windows, then the grid settling; no frame shows both.
- No transition time (TransitionMs 0): overview, then the grid with none of the overview's windows, then the plain desktop after closing.
- Not verified: the search view crossfade with long durations, other layouts, the dock changing look between views (it switches at once).

## Placement of elements, and the workspace switch (2026-11-27)
- `SearchPlacement` (Top, Bottom, Left, Right): the search bar sits above or below the windows or as a narrow column beside them. `TopBarEdge` (Top, Bottom, Left, Right): the edge of the panel that persists into the overview and grid (and where `apply-topbar.sh` creates it); the mirror and the layout insets use `Constants.onEdge()`. Together with `Placement` (strip), `DockEdge` (dock) these are the edge keys; elements can therefore sit on any axis. Not built: an explicit order list when two elements share an edge (the strip stays outermost, the search next to the windows) and the dots follow the strip. Verified live: search Bottom, Left and Right. Not verified: the top bar on a side or bottom edge (script path not run), search on a side with the Side layout.
- Switching workspaces inside the overview with the Slide mode only scrolls: the incoming windows no longer fade in (`Transitions.switchOpacity` is 1 unless the Fade mode is chosen). This was my reading of "no need for window to fade in when scrolling the window grid, just scroll"; it was not run side by side with the old behaviour.

## Search floats over its edge (follow-up)
The search bar no longer takes space from the workspaces. It is an overlay centred along its own axis (horizontally for Top/Bottom, vertically for Left/Right) and the workspace boxes use the whole area, so they are larger than before. A plain window grid (no boxes) still keeps clear of the bar so windows do not run under it. Verified live: Top (boxes taller, bar centred above them), Left (bar centred vertically on the left), and the flat layout (windows below the bar).
