# 0002: Take over the bare Super key via kwinrc ModifierOnlyShortcuts

Status: accepted (to be verified in the helper spike)

## Context
Gnomify needs a bare Super tap (overview) and a second tap (app grid). A `ShortcutHandler` in the effect can't bind a modifier alone, and Plasma's launcher already owns it.

## Decision
Use KWin's supported modifier-only shortcut hook: `kwinrc` group `[ModifierOnlyShortcuts]`, key `Meta`, value `service,path,interface,method` (a D-Bus call made on a bare Super release). Point it at a small Gnomify helper service instead of `org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell activateLauncherMenu`.

- The helper owns the tap/double-tap timer and calls the effect (`invokeShortcut GnomifyOverview`) or the app grid.
- No conflicting-menu trick is needed: we replace the launcher's slot, which is the documented path. `Alt+F1` and the Plasma launcher widget remain available.
- `scripts/install.sh` must back up the previous `Meta` value and restore it on `--uninstall`. Apply with `qdbus6 org.kde.KWin /KWin reconfigure`.

## Evidence
- `libkwin.so.6` contains the `ModifierOnlyShortcuts` string; this machine's `kwinrc` has no override, so the built-in default (launcher) is in effect; `org.kde.PlasmaShell.activateLauncherMenu` exists on D-Bus.

## Not yet verified
- Exact value format and that Wayland delivers the call on release without other keys; confirmed in the helper spike. If it fails, Tier 2 (C++ patch) is the fallback.

## Config
`SuperTapAction` and `SuperDoubleAction` (see README) choose what each tap does; a `None` value falls back to the Plasma launcher.
