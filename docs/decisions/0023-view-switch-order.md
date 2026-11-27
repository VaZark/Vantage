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
