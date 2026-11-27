# 0007: The application grid reuses Kicker's models

Status: accepted

## Context
The second Super press should open a GNOME-style app grid. Writing an app index duplicates Plasma (trait 1).

## Decision
- App list and launching: `org.kde.plasma.private.kicker` `AppsModel` (the model behind Kickoff/Kicker), created once in `main.qml`. Favorites: `KAStatsFavoritesModel`. Search is a local name/description filter over those entries; KRunner (Milou) stays for the overview search.
- `AppsModel` returns nothing without an `appletInterface`; a bare `Item` is enough. It is grouped by category even with `flat: true`, so `AppGrid.qml` walks each group with `modelForRow()` and de-duplicates by `favoriteId`. Launching calls `trigger()` on the group's sub-model.
- Scrolling `GridView`, not pages: simpler, and keyboard navigation is built in.
- The grid is a mode of the same effect (`gridMode`), not a second effect, so Super in the overview switches straight to it. `GnomifyGrid` toggles, `GnomifyGridOpen` only opens. Super, Esc or a backdrop click closes.
- Keys: `GridColumns`, `GridShowFavoritesFirst`.

## Limits
- `org.kde.plasma.private.*` is not a stable API; a Plasma update may change it.
- Favorites-first reads the rows of `KAStatsFavoritesModel` (its `favorites` list is deprecated and returns nothing). On this machine that model was empty (launcher favorites live in the applet config), so ordering is plain A-Z here and favorites-first is untested with real data.
- Keyboard focus needs `forceActiveFocus()` when the grid is created (a `focus` binding alone left the field without keys).
