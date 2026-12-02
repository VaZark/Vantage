# 0039: The dock keeps its own pin list

Status: accepted

## Context
The dock's pinned apps came from Plasma's favourites (`KAStatsFavoritesModel`, KActivities). Unpinning an app did not stay: the link rows live in one database shared by every launcher (agent `org.kde.plasma.favorites.applications`, scope `:global`), and the model lists every linked app, appending those missing from Vantage's order list. Discover, System Settings, Elisa and Kontact (Plasma's default pins, left by Kickoff) therefore came back at the end of the dock after each reload. Vantage cannot clean rows that other launchers own.

## Decision
- `PinStore.qml` (one instance in `main.qml`) keeps the pins in `~/.config/vantage/dock-pins.json` (`DockPinsFile` overrides it): `{"pins":["org.kde.dolphin.desktop", ...]}`, in dock order. Plumbing is the same as `FolderStore` (ADR 0015).
- Same call names as the old model (`isFavorite`, `addFavorite`, `removeFavorite`, `moveRow`), so the menus, drops and drags are unchanged.
- No file yet: the dock shows the panel's launchers as before, and the first pin or unpin starts from that list. A file with an empty list is respected (the user unpinned everything).
- `DockFavoritesSource=Auto` now means "own list once it exists, else the panel". The "more than half the catalogue" guard of ADR 0030 is gone, since the seeding fault it worked around no longer applies.
- Plasma's favourites are no longer read or written. The old `org.kde.gnomify.favorites` data stays in the database, unused.

## Consequences
Pins are no longer shared with Plasma launchers. Pins made in Kickoff do not appear in the dock any more.
