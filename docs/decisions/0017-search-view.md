# 0017: Typing opens a dedicated search view

Status: accepted

## Context
Typing in the overview used to filter the window grid and show a short KRunner list only when no window matched (0004). The user wants GNOME's behaviour: "Search should be search view not window search."

## Decision
- While the query is non-empty and `SearchMode` is `View` (default), `SearchView.qml` is shown over the whole overview body and the body crossfades out (`ScreenView.searchFade`, 200 ms, 0 with Transition None). The window grid is not filtered any more and is hidden underneath. `SearchMode` `Windows` keeps the old filter.
- Layout follows GNOME Shell: search entry centred at the top, one centred results column (680 px at 1080p, scaled with screen height), one group per provider with the provider icon on the left and rows (large icon, title, one-line description) on the right. The selected row is a rounded pill (Kirigami text colour at low alpha, so it works in light and dark). First result is selected on open.
- Results: `Milou.ResultsModel` (the model behind `Milou.ResultsView`, already used by `SearchResults.qml`), `limit` = `SearchMaxResults`. The view reads the model's category/display/decoration/subtext roles, merges categories into kinds and orders them: calculator/unit answer (plain text row), Applications, Files and documents (KRunner returns many mime-type categories, all merged), System Settings, Other, Windows. Windows come from KRunner's windows runner and are dropped with `SearchIncludeWindows` off. Each group shows 5 rows then an "N more" expander (mouse, or Right at the end of the text). Empty result: "No results".
- Keys: Up/Down/Tab/Shift+Tab move across all groups (wrapping), Enter runs the selection, Esc clears the query (back to the overview), a second Esc closes. Run goes through `ResultsModel.run()`, then the overview closes, unless the runner asked for a query change (`queryStringChangeRequested`, applied to the search text). `run()` returns false for the calculator, so closing does not depend on it.
- Hooks in shared files are small: `effect.searchView` in `main.qml`; in `ScreenView.qml` a Loader plus the opacity and focus lines; `OverviewBody.qml` filters only in Windows mode; `SearchBar.qml` gained a `keyPressed` signal fired before the field handles a key (a QQC2 text field swallows Tab, so an ancestor handler never saw it). `AppGrid`'s own search (`gridText`) is untouched.
- The search view's entry is a second `SearchBar` bound to the same `searchText`; the first typed character lands in the overview's entry, then the view appears and takes focus.

## Not done
Per-provider icons are fixed names per kind (first result's icon for Other); no result actions (Shift+Enter), no middle/ctrl-Enter, no fuzzy search, no keyboard-only way to expand "N more" other than Right.

## Verified / not
qmllint clean. Live under throwaway effect ids with a forced query: grouped layout, pill selection, N more, windows group last, calculator row first, Up/Down/Tab navigation, Esc clearing back to the overview, Enter on a settings result launched it (run returned true). Not verified visually: overview closing after Enter (other agents' overviews were on screen), calculator Enter, light theme, multi-monitor, Windows mode, IncludeWindows off, `SearchMaxResults` extremes.
