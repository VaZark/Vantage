# 0013: Panel and dock are hidden in the overview by default

Status: accepted

## Context
The effect covers the whole output, so the Plasma panel and any Gnomify dock are not visible while the overview is open. It mirrored them on top (`DockMirror`, option `ShowDock`). The user wants them straight-up hidden: they are desktop furniture, and the overview should get the whole screen. An auto-hide with edge-reveal was tried and dropped as unwanted.

## Decision
`ShowDock` (Bool, never released) is replaced by `PanelInOverview` (Enum: `Hidden` default, `Overlay`). `Hidden` loads nothing; `Overlay` keeps the live-thumbnail mirror. Panels were already excluded from the window grid and workspace thumbnails.

## Verified / not
qmllint and schema validation pass; the default path only skips a Loader. Not re-screenshotted live because other agents' test effects were loaded at the time.
