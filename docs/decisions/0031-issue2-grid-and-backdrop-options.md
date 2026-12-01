# 0031: Grid and backdrop options from issue #2

Status: accepted

## Decisions
- Solid backdrops reuse the existing flat rectangle in `ScreenView.qml`: `GridBackground=Solid` (grid only) and `WorkspaceBackground=Flat` both take their colour from `GridBackgroundTint` / `WorkspaceBackgroundTint`; empty means the theme colour. Key names end in `Tint` so the settings generators show a colour field.
- `GridAnimation` gains `SlideUp` and `SlideDown` (appended, existing enum values unchanged). The grid travels its full height; opacity reaches 1 in the first quarter so it is visible while moving. Close runs the same animation backwards.
- Folder width: `GridFolderWidth` (percent, 0 = old automatic sizing) stretches the cell width only; icons keep their size. `GridFolderColumns` replaces the fixed 3.
- `GridPadding` replaces the hard-coded side margin when above 0. `GridLabelSize` scales the label font and the reserved label height. Row and column gaps already existed.
- Paging: `GridSwipeThreshold` and `GridFlickVelocity` act in `PagedGrid.qml` on drag end; the ListView's own half-page snap still applies as a fallback.

## Verified
`qmllint` clean on every changed file; `gen-config-ui.py` regenerated. Not run in a live KWin session: motion, drag feel and the folder stretch are unchecked.
