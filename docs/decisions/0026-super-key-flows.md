# 0026 Super key flows

Status: accepted

Three settings, one per state Vantage is in, each naming the next state: **Super with nothing open** (overview / application grid / nothing), **Super in the overview** (go to the grid / close / nothing), **Super in the application grid** (close / back to the overview / nothing). The flows people ask for from GNOME extensions are combinations: overview first then grid (default: Overview, Grid, Close), grid first (Grid, Overview, Close), grid only (Grid, Close or Nothing, Close), overview only (Overview, Close, Close), grid and overview swapping with each press (Grid, Grid, Overview). Dedicated shortcuts (`VantageOverview`, `VantageGrid` and the open-only ones) remain in System Settings > Shortcuts for people who want separate keys. Not done: choosing what Escape does inside the grid, and a double-press timer (state-based on purpose, so a single press never waits).
