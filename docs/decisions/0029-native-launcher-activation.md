# 0029: Native launcher activation replaces the Super takeover

Status: accepted. Supersedes 0006.

## Context
0006 took bare Super from Plasma by editing kglobalaccel and binding `Meta` in the effect. That needs a backup/restore script, a config key and a manual step, and fights Plasma over a key it owns.

## Decision
- The Vantage Launcher applet (`plasmoid/vantage-launcher`, id `io.github.vazark.vantage.launcher`; it began as the workspace indicator and was renamed) also provides `org.kde.plasma.launchermenu`, so it takes Kickoff's place on the panel instead of a separate launcher applet (a first draft had one; merged to reuse the existing widget). Its icon is the workspace pill. Plasma binds Meta and Alt+F1 to whichever launcher is on the panel and activates it like Kickoff.
- On activation the applet calls `org.kde.kglobalaccel /component/kwin invokeShortcut VantageLauncherActivate`. The effect runs `superPressed()`, so the state machine of 0026 stays in the effect and the applet holds no state.
- Removed: `scripts/super-takeover.py`, `install.sh --enable-super/--disable-super`, the `OverviewUseSuper` key, the effect's `VantageSuper` handler and the Super dialog in the tweaks app.
- Migration: the only user (private repo) migrated by hand with a one-off script (restore the saved launcher keys, `unRegister` the stale `VantageSuper` action, delete `OverviewUseSuper`), then the script was deleted. A new install needs none of it. A stale `VantageSuper=Meta` line in `kglobalshortcutsrc` would compete with the applet; remove it if one ever shows up.

## Evidence (live session, Plasma 6, Wayland, injected key presses)
- Bare Super reaches plasmashell's "activate application launcher", then the applet, then `VantageLauncherActivate`. A second Super while the effect shows the overview still arrives (the effect's keyboard grab does not block it) and opens the grid; a third closes it. One `invokeShortcut` per press, so no double dispatch. Escape closes the overview. No Meta-release handling is needed in the effect.
- `invokeShortcut(QString)` exists on `/component/kwin`.

## Consequences
- The user must put the applet on a panel (replace Kickoff, Show Alternatives). Until then Super opens whatever launcher they have. Rollback is switching back to Kickoff.
- Without a launcher widget on any panel, Super does nothing (Plasma has no launcher to activate).
- KWin caches QML per URL, so a reloaded effect may keep old handlers; test with a fresh effect id (skill `kwin-effect-dev`).

## Not verified
Multi-monitor, key repeat, a panel click on the applet icon, Alt+F1 through the applet, a vertical or floating panel.
