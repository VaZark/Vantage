# 0002: Take over the bare Super key via kwinrc ModifierOnlyShortcuts

Status: superseded by 0006 (Plasma does not use this hook; see 0006)

## Context
Vantage needs a bare Super tap (overview) and a second tap (app grid). A `ShortcutHandler` in the effect can't bind a modifier alone, and Plasma's launcher already owns it.

## Decision
Use KWin's supported modifier-only shortcut hook: `kwinrc` group `[ModifierOnlyShortcuts]`, key `Meta`, value `service,path,interface,method` (a D-Bus call made on a bare Super release). Point it at a small Vantage helper service instead of `org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell activateLauncherMenu`.

- The helper owns the tap/double-tap timer and calls the effect (`invokeShortcut VantageOverview`) or the app grid.
- No conflicting-menu trick is needed: we replace the launcher's slot, which is the documented path. `Alt+F1` and the Plasma launcher widget remain available.
- `scripts/install.sh` must back up the previous `Meta` value and restore it on `--uninstall`. Apply with `qdbus6 org.kde.KWin /KWin reconfigure`.

## Evidence
- `libkwin.so.6` contains the `ModifierOnlyShortcuts` string; this machine's `kwinrc` has no override, so the built-in default (launcher) is in effect; `org.kde.PlasmaShell.activateLauncherMenu` exists on D-Bus.

## Implementation
`helper/` holds a Gio-based Python service (`org.vantage.Helper`, `/org/vantage/Helper`, method `SuperPressed`), chosen because python-gobject is installed and dbus-next and PyQt6 are not. The binding is `org.vantage.Helper,/org/vantage/Helper,org.vantage.Helper,SuperPressed`. It is opt-in via `scripts/install.sh --enable-super`; the original value (or "unset") is saved in `~/.local/state/vantage/`. Actions run `qdbus6` commands: `Overview` invokes `VantageOverview` through `org.kde.kglobalaccel`, `Grid` and `None` call `activateLauncherMenu`. The tap window is 300 ms and is a CLI/env option, because the schema in `effect/` has no key for it.

## Verified
- Tap/double-tap timing, config parsing and the installer backup/restore round trip (sandboxed XDG dirs) pass tests.

## Not yet verified
- On a live session: that KWin accepts the value format and calls the helper on a bare Super release on Wayland, with no other keys.
- The exact `invokeShortcut` D-Bus signature and that the `Grid` path behaves as intended.
- D-Bus/systemd activation of the helper, and `qdbus6` reconfigure. None of these ran on the live session.
- Latency: every single tap waits for the window; whether that feels acceptable is untested.
- If the hook fails, Tier 2 (C++ patch) is the fallback.

## Config
`SuperTapAction` and `SuperDoubleAction` (see README) choose what each tap does; a `None` value falls back to the Plasma launcher.
