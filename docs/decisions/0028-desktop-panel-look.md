# 0028: Desktop panel background through a one-file Plasma theme

Status: accepted.

## Context
The overview and the app grid each have their own panel background (`OverviewPanelBackground`, `GridPanelBackground`). The real desktop panels need their own, separate setting: follow the theme, a fixed colour, or transparent. Plasma panels only offer Adaptive/Opaque/Translucent; the colour comes from the Plasma theme's `widgets/panel-background` SVG.

## Decision
- Keys `DesktopPanelBackground` (Theme/Fixed/Transparent), `DesktopPanelTint`, `DesktopPanelOpacity`.
- `scripts/apply-panel-look.py` writes the theme `vantage-panel` (only the panel SVG, in the default, `translucent/` and `opaque/` variants; the rest falls back to the default theme) from the stock SVG: Fixed renames the stylesheet so Plasma stops recolouring it and sets the colour and opacity; Transparent also sets opacity 0 and hides the shadows. Theme mode reselects the theme saved in `~/.local/state/vantage/desktop-theme.json`.
- Nothing runs until the user runs the script (as with the other `apply-*` scripts).

## Consequences
- It changes the Plasma theme for every panel (and anything else using the panel background), not one panel.
- Only meant for users on the default Plasma theme; another theme is replaced until Theme mode restores it.

## Not verified
- The SVGs render (rsvg) but the script was not applied to the live session.
