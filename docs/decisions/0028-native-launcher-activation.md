# 0028: Native launcher activation replaces the Super takeover

Status: accepted. Supersedes 0006.

## Context
0006 took bare Super from Plasma by editing kglobalaccel and binding `Meta` in the effect. That needs a backup/restore script, a config key and a manual step, and fights Plasma over a key it owns.

## Decision
- `plasmoid/vantage-launcher` is a Plasma applet that provides `org.kde.plasma.launchermenu`, so it appears under Show Alternatives next to Kickoff. Plasma binds Meta and Alt+F1 to whichever launcher is on the panel and activates it like Kickoff.
- On activation the applet calls `org.kde.kglobalaccel /component/kwin invokeShortcut VantageLauncherActivate`. The effect runs `superPressed()`, so the state machine of 0026 stays in the effect and the applet holds no state.
- Removed: `scripts/super-takeover.py`, `install.sh --enable-super/--disable-super`, the `OverviewUseSuper` key, the effect's `VantageSuper` handler and the Super dialog in the tweaks app.
- Migration: `scripts/migrate-native-launcher.py`, run by `install.sh`, is idempotent. It restores the launcher keys saved by the old takeover, unregisters the stale `VantageSuper` action (kglobalaccel keeps its `Meta` binding otherwise, which then competes with the applet) and deletes the `OverviewUseSuper` key. Delete the script once no install can still carry a takeover.

## Evidence (live session, Plasma 6, Wayland, injected key presses)
- Bare Super reaches plasmashell's "activate application launcher", then the applet, then `VantageLauncherActivate`. A second Super while the effect shows the overview still arrives (the effect's keyboard grab does not block it) and opens the grid; a third closes it. One `invokeShortcut` per press, so no double dispatch. Escape closes the overview. No Meta-release handling is needed in the effect.
- `invokeShortcut(QString)` exists on `/component/kwin`.

## Consequences
- The user must put the applet on a panel (replace Kickoff, Show Alternatives). Until then Super opens whatever launcher they have. Rollback is switching back to Kickoff.
- Without a launcher widget on any panel, Super does nothing (Plasma has no launcher to activate).
- KWin caches QML per URL, so a reloaded effect may keep old handlers; test with a fresh effect id (skill `kwin-effect-dev`).

## Not verified
Multi-monitor, key repeat, a panel click on the applet icon, Alt+F1 through the applet, a vertical or floating panel.
