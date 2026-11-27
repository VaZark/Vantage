# 0021: GNOME grid defaults, gaps and tap claiming

Status: accepted

## Decisions
- Defaults follow GNOME: Pages mode, 96 px icons, 6 columns, 4 rows.
- Tiles keep a fixed size (icon + label); leftover space is a gap. `GridRowGap` / `GridColumnGap` set a fixed gap, 0 spreads the free space. Padding is never grown to create spacing.
- Folder tile is always a 3x3 preview. The open folder is GNOME's dialog: three columns, up to three rows before it scrolls, big editable title with a pencil on hover.
- Bug: a click on a folder, a page dot or a workspace tile closed the overview. `TapHandler` only takes a passive grab, so the backdrop's tap handler also fired. Interactive items now call `effect.claimTap()` on press and the backdrop and grid ignore claimed gestures.

## Verified live (real pointer clicks)
Page dot changes page, folder click opens the dialog, title click focuses the field with a cursor. Typing a new name was not tested live (no keystrokes into the session); the rename path is unchanged.
