# 0016: Workspace boxes in the Gnome and Side layouts

Status: accepted

## Context
The request: GNOME-style workspaces as contained boxes, each with its own wallpaper and its own windows inside. Until now the Gnome layout showed a small thumbnail strip and one shared window grid for the current workspace. COSMIC stays the flat layout without boxes.

## Decision
- `WorkspaceBoxes.qml` (a carousel) and `WorkspaceBox.qml` (one box) are new files. `OverviewBody` shows the carousel in place of its shared `WindowGrid` when a layout sets `boxed` (Gnome and Side do, Cosmic does not).
- A box is a rounded `Kirigami.ShadowedTexture` of `WorkspaceWallpaper` (so `WorkspaceWallpapers` and `WorkspaceBackground` apply as in the strip), a thin border, and the current box has a highlight border. Inside it sits the existing `WindowGrid`, that is KWin's `WindowHeap` with a `WindowFilterModel` filtered to that box's desktop and the output (ADR 0004). No new window layout code.
- Carousel: the current box is large and centred, neighbours are smaller and dimmer and peek in from the sides. `Placement` Left or Right gives the vertical (V-Shell) stack, Top and Bottom the horizontal one; Side is always horizontal. The row slides with an animated fractional `position`.
- Interactions: tap an off-centre box = switch to it; tap empty space in the current box = close the overview (like the strip tile); tap a window = activate it and close (WindowHeap's own behaviour); drag a window thumbnail onto another box = `window.desktops = [desktop]`, using the same `kwin-window` drop keys as `WorkspaceTile`; wheel and PageUp/PageDown still go through `ScreenView.switchDesktop`; arrow keys navigate the current box's heap.
- The box does not clip its windows, so a dragged thumbnail stays visible when it leaves the box. A box with a drag in progress is raised above its neighbours.
- Config: `WorkspaceBoxes` (default true), `WorkspaceBoxScale` (50-100, default 80, percent of the window area, aspect follows the screen), `WorkspaceBoxSpacing` (0-200 px, default 24). `WorkspaceBoxes=false` restores the strip plus shared grid unchanged.
- The strip is hidden while boxes are on (the boxes already show every workspace, a second row of thumbnails is redundant). `ShowWorkspaces` and `MiniWindows` keep their meaning for the strip when `WorkspaceBoxes=false`. Dots follow `ShowWorkspaceDots` and sit on the `Placement` edge.
- Search: the search bar still lives in `OverviewBody`. While a query is typed the boxes give way to the shared grid of the current workspace (filtered by the query), then KRunner results, as before. `WindowGrid` got a `shown` flag (null model) so the hidden shared grid holds no windows while boxes show them.

## Cost cap
One `WindowHeap` per box is expensive (a delegate with a live `WindowThumbnail` per window). Only boxes within `Constants.WorkspaceBox.LiveRange` (1.6 steps) of the carousel position get a heap, i.e. the current workspace and its neighbours (plus whichever pass by during a slide). Further boxes are not drawn at all. With wrap-around (last to first) the row slides across all boxes, the heaps of boxes that come near are created on the way.

## Limits
- The Zoom transition's fly-in starts from window positions relative to the screen, so windows of the current box fly towards the box, which is not exactly where the box lies. Cosmetic.
- Tapping a window of an off-centre box activates it, and KWin then switches to its workspace.
- No "new workspace" slot and no reorder, as before.
- The `TypeError ... activeFocusItem of null` from `WindowHeapDelegate.qml:182` can appear in the journal for heaps that are not yet in a window; it comes from KWin's own delegate code and was also seen without boxes being the cause of any visible fault.

## Verification
- qmllint clean.
- Rendered in a nested virtual KWin (own D-Bus session, throwaway effect id): boxes with windows inside, neighbours both sides showing their own windows, switching workspace, `Placement=Left` vertical stack with dots in one column, `WorkspaceBoxes=false` strip plus shared grid unchanged. Wallpaper images could not be seen there (the nested session has none); the single real-session screenshot showed the Plasma wallpaper in each box.
- Not verified: clicking an off-centre box, drag between boxes, wheel and PageUp/PageDown, keyboard navigation inside a box, typing a search while boxed, `WorkspaceBoxScale`/`WorkspaceBoxSpacing` values other than the defaults, Slide/Zoom transition with boxes, multi-output. Mouse injection into the real session was not possible: other agents' test effects kept taking the overview. These paths reuse WorkspaceTile's drop code and ScreenView's wheel/key handlers unchanged.

## Leaving the overview: the box becomes the desktop (2026-11-27)
Artifacts when closing to the desktop came from the workspaces themselves: the box border, its shadow, rounded corners and dimming were still visible as the windows landed, the neighbouring boxes faded slowly, and the box wallpaper only covered part of the screen. Now, as the overview closes, (1) the frame of the box (border, shadow, corners, dimming) is gone before the overview is half closed, (2) the neighbouring boxes fade out in the first half, and (3) the current box grows until its wallpaper fills the whole output (and shrinks into place when the overview opens), so the wallpaper flows to the screen edges. This is what KWin's own Grid View does when a desktop is picked (its desktop thumbnail zooms to the full screen), built from the same pieces already used (the wallpaper item, `WindowHeap`, the effect progress); no new component. Verified live on a 3 s close: the frame is gone early, the wallpaper fills the screen in the later frames with no ghost of a neighbour. Not verified: the opening direction frame by frame, vertical carousels, the strip tiles.

## One factor for wallpaper and windows (follow-up)
The windows were offset before they scaled down because the grid inside the growing box was laid out for the box's size at that moment (its slots moved while the windows flew), and the wallpaper and the windows used different easings. Now (1) the window grid of a box is laid out for the box at rest (`steadyX/Y/Width/Height`), and (2) windows and box growth share one value, `effect.overviewVal`, animated InOutCubic over the transition time, which is how KWin's own overview drives its windows (`overviewVal` in its Main.qml: the delegates' `partialActivationFactor` and `gestureInProgress`). No timing code of our own is left between them. Verified on a 3 s close: the box rectangle grows and the window grows with it frame by frame. Not verified: the opening direction frame by frame, neighbour boxes, switching workspaces during the animation.
