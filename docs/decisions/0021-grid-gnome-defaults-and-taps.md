# 0021: GNOME grid defaults, gaps and tap claiming

Status: accepted

## Decisions
- Defaults follow GNOME: Pages mode, 96 px icons (shrinking to fit), 7 columns, 5 rows (one more of each than GNOME at the user's request).
- Tiles keep a fixed size (icon + label); leftover space is a gap. `GridRowGap` / `GridColumnGap` set a fixed gap, 0 spreads the free space. Padding is never grown to create spacing.
- Folder tile is always a 3x3 preview. The open folder is GNOME's dialog: three columns, up to three rows before it scrolls, big editable title with a pencil on hover.
- Bug: a click on a folder, a page dot or a workspace tile closed the overview. `TapHandler` only takes a passive grab, so the backdrop's tap handler also fired. Interactive items now call `effect.claimTap()` on press and the backdrop and grid ignore claimed gestures.

## Verified live (real pointer clicks)
Page dot changes page, folder click opens the dialog, title click focuses the field with a cursor. Typing a new name was not tested live (no keystrokes into the session); the rename path is unchanged.

## Folder backdrop: blur the top layer, do not dim twice
Before, an open folder put a 55% black rectangle over the whole screen, on top of the backdrop that already carries a 70% theme-colour tint, so the background was darkened twice. Blur my Shell (README) does it the other way round: the overview uses a static blur of the wallpaper, and the app-folder background uses a dynamic blur of what is under it. Here the backdrop stays blurred and tinted once (ScreenView); an open folder blurs only the app tiles (`ShaderEffectSource` + `FastBlur` in FolderLayer, sharp tiles hidden meanwhile) with no extra black. Measured live: backdrop pixels are identical with the folder closed and open.
Not verified: V-Shell's own implementation (not read). The backdrop blur is still a live `FastBlur`, not a cached image.
