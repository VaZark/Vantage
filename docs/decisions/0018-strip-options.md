# 0018: Workspace strip options

Status: accepted

## Context
The strip size, gap and corner radius were hard-coded, and there was no label or remove button. The request: thumbnails configurable "with zero being hide like V-Shell".

## Decisions
- **`WorkspaceThumbnailScale`** is the tile height as a percent of the screen's shorter side (0-40). For a vertical strip the tile width follows from the screen aspect, so one number means the same tile size in both orientations. 13 percent is about the old 8 gridUnit tile at 1080p. A vertical strip used to be wider (12 gridUnits); it is now 13 percent too, a little narrower than before.
- **0 hides the strip** and the layouts give the space back (`stripShown` in `GnomeLayout`/`SideLayout`, and `WorkspaceStrip.thickness` is 0). `ShowWorkspaces=false` stays an override that hides regardless.
- **-1 is automatic and the default.** Workspace boxes (0016) are on by default and hide the strip, so a plain default of 13 would change the default look, and a default of 0 would remove the strip for people who turn boxes off. Automatic means 13 without boxes and hidden with boxes. Any value from 0 up is explicit: with boxes on, a value above 0 shows the strip next to the boxes. The resolution lives in `constants.js` `stripScale()`, used by the strip and both layouts.
- **`MiniWindows`** keeps its meaning (maximum window previews per thumbnail, 0 hides them).
- **`WorkspaceThumbnailLabels`** None/Number/Name draws a small pill bottom-left, always visible (V-Shell also has hover-only; not done).
- **`WorkspaceThumbnailCloseButton`** shows an x on a hovered tile and calls `KWinComponents.Workspace.removeDesktop(desktop)` (present in the 6.8.3 QML API; verified live). Offered only when the desktop has no window (minimized windows and windows on all desktops count as windows) and more than one desktop exists. Windows are never closed or moved by it. Note this button removes the real desktop, so it defaults to off.
- **`WorkspaceThumbnailSpacing` / `WorkspaceThumbnailRadius`** in pixels. Defaults 8 and 5 approximate Kirigami's `largeSpacing` and `cornerRadius` at the default font; they are fixed pixels now, so they no longer follow the font size.
- The tweaks UI groups all `WorkspaceThumbnail*` keys under Overview via the prefix in `tweaks/groups.json`.

## Verified
Live in a throwaway effect id on Plasma 6.8.3: scale 0, 6, default and 28; labels Number and Name; spacing 20 with radius 16; `MiniWindows` 0 and 1; boxes default (no strip), boxes with scale 13 (strip beside boxes), boxes off. Close button: created a temporary fourth desktop, hovered it (x appears only on that empty tile), clicked, desktop count went 4 to 3, the original three desktops were untouched.

## Not verified
Vertical strips (Placement Left/Right and the Side layout) were not run live; the maths is the same code path. Multi-screen and the guard against removing the last desktop were not exercised (it is a plain `desktopCount > 1` check).

## Strip above the boxes (2026-11-27)
The existing Plasma-backed strip (`WorkspaceStrip`, which uses KWin's wallpaper and window thumbnails) is now shown above the workspace boxes by default, scaled down to 8 % (automatic value for boxes was 0 = hidden; without boxes it stays 13 %). Same options as before: `WorkspaceThumbnailScale` (0 hides), labels, close button. Verified live: three small thumbnails at the top, the current one outlined, the boxes below.

Update the same day: the strip above the boxes is off by default again (`ShowStripWithBoxes=false`); when turned on, the automatic size is 6 % (smaller than the 8 % first tried). The dock window thumbnails (`DockThumbnails`, already off) default to 56 px wide instead of 72.
