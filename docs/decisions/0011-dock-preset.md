# 0011: An optional second dock is a Plasma panel preset

Status: accepted

## Context
0005 only reshapes the user's existing panel. Users asked for a real, optional GNOME-style dock (menu button, favourites, running apps) without giving up their normal panel. Trait 1 still holds: no dock code.

## Decision
- `scripts/apply-dock.sh --create-dock` creates a second Plasma panel through `org.kde.PlasmaShell.evaluateScript`: floating, `lengthMode = "fit"`, centered, `location` from `DockEdge`, thickness `DockSize + 8`. It holds only the menu button and `org.kde.plasma.icontasks`.
- The menu button is the launcher type found on the original panel (kickerdash, kickoff, ...), else kickoff. `MenuButton=false` omits it; `--menu-position start|end` places it.
- icontasks is icon-only (the applet default), grouped (`groupingStrategy=1`), shows all desktops, no separate launchers. Its `launchers` are a copy of the original panel's pinned list; `ShowFavorites=false` leaves them empty. Running apps appear because it is a task manager.
- The dock panel id is stored in `~/.local/state/vantage/dock-panel-id`. Re-running finds that panel, updates its properties and rebuilds its widgets, so there are never duplicates. A stale id (for example after `--restore`) just creates a new dock. `--remove-dock` deletes that panel and the id file.
- The original panel is untouched unless `--hide-original` is given: it is then set to `autohide`; its previous mode is saved in `original-panel-hiding` and put back by `--remove-dock`. `--autohide [off|autohide|dodge]` sets the dock's own visibility (`none`, `autohide`, `dodgewindows`).
- The original-panel picker of the existing path skips the tracked dock, so plain `apply-dock.sh` still means "the original".
- `--dry-run`, `--backup` and `--restore` work as before. A backup copies the appletsrc, which includes the dock.
- `DockMirror.qml` already mirrors every panel window into the overview, so the dock appears there with no effect change.

## Findings that shaped the code
- Writing `launchers` in the same script that adds the applet is lost: the new applet resets it. The list is written in a second `evaluateScript` call 2 s later, as an array. A comma-joined string becomes a single broken launcher in memory (blank icon); this also affected the 0005 write path, now fixed.

## Not done / proposed keys
No keys were added (`main.xml` is out of scope). If wanted later: `DockAutoHide` (Off, AutoHide, Dodge), `DockMenuPosition` (Start, End), `DockFloating`. Until then they are command-line flags.

## Limits
- Thickness is only an approximation of icon size; Plasma may clamp it.
- The dock goes on screen 0. Multi-screen placement is not handled.
- `--autohide`, `--hide-original` and `--menu-position end` were checked with `--dry-run` only.
