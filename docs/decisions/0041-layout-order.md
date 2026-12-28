# 0041: a position per element, workspace orientation on its own

Status: accepted (supersedes the placement settings of 0018 and 0040)

## Context
Where things sat was spread over `Layout`, `Placement`, `SearchPlacement` and `GridWorkspacesPlacement`. A first replacement put everything on one axis, which tied the direction of the workspaces to where each element could sit: with vertical workspaces, search and thumbnails were forced into columns. Other desktops treat these as separate things: COSMIC lists workspaces on the left when they are vertical and on top when horizontal; V-Shell for GNOME has separate settings for orientation and for the position of thumbnails, dash and search.

## Decision
- `WorkspaceOrientation` only says which way the workspaces run and slide.
- Each element has a position: `ThumbnailsPosition`, `SearchPosition`, `DotsPosition`. Auto (thumbnails, dots) is COSMIC's rule. Separate drop-downs, so that System Settings, which cannot show a reorderable list, still offers them. The dock keeps `DockEdge`; the workspaces are the centre.
- **One rule:** the dock takes its edge first, then each element in `OverviewStack` order takes a band off its edge of what is left. Order so decides both who is outermost on a shared edge and who owns a corner; no separate setting for either.
- What is centred on the screen stays centred beside a neighbouring edge's band where there is room.
- **The box does not make way** (now only with `WorkspaceBoxScaleAuto` off, see 0045). The workspace box is sized from the whole overview area and centred there; elements use the room around it and shrink it only by what does not fit (`fitBox`). Dots innermost on their edge hug it, `WorkspaceDotsGap` away. A search bar on top or bottom keeps 1.5 grid units above and 0.5 below, except next to the dots, which bring their own gap.
- The app grid stays a top-to-bottom stack (`GridStack`), as GNOME's and COSMIC's launchers are.
- Everything but the workspaces and the applications can be switched off.

## Presets
`gnome`, `ubuntu`, `gnome-vertical`, `cosmic`, `cosmic-horizontal`, `plasma`, `elementary`. COSMIC's sides were read from its source; the others follow the desktops' documented or familiar layouts and were not compared pixel by pixel. Cinnamon's grid of workspaces is a different view and is not covered.

## Migration
`scripts/upgrade.sh` runs `vantage_config.py migrate-layout`: every released placement setting maps to the new ones without loss. It also converts the unreleased one-axis settings. `apply-preset.sh` runs it too, so older backups and exports still restore.
