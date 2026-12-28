---
name: kwin-effect-dev
description: Install, reload, debug and lint the Vantage KWin QML effect and KWin script on Plasma 6 Wayland. Use when changing anything under effect/ or script/, or when an effect fails to load.
---

# KWin effect dev loop (Plasma 6, Wayland)

## Install (symlinks, so edits are live)
`scripts/install.sh` links `effect/` to `~/.local/share/kwin/effects/vantage` `script/` to `~/.local/share/kwin/scripts/vantage-script` and the Vantage Launcher applet into `~/.local/share/plasma/plasmoids/`.

## Reload
- Effect: `qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect vantage; qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage`
- Script: `qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript vantage-script` then `loadScript <path> vantage-script`, then `start`.
- QML is cached: if a change is ignored, reload the effect; as a last resort `qdbus6 org.kde.KWin /KWin reconfigure`.

## Debug
- Logs: `journalctl --user -b -f | grep -iE 'kwin|vantage|qml'`
- Script `print()` output also lands there.
- Lint: `qmllint -I /usr/lib/qt6/qml effect/contents/ui/*.qml`

## Reference implementations on disk
- `/usr/share/kwin/effects/cube`: a working third-party QML SceneEffect (metadata, config xml, ui).
- Built-in Overview QML is compiled into kwin; read it from the upstream `kwin` repo `src/plugins/overview/qml/`.

## Rules
- Never edit `/usr/share/kwin`. All installs go to `~/.local/share/kwin`.
- A crash in the effect can take down the compositor session. Test risky changes on a spike branch and keep a TTY ready.

## Stale QML after reload
KWin caches QML components per URL for the life of the process, so unload/load or `reconfigure` can keep running old code. To test edits reliably, load a throwaway copy under a fresh effect id: make `~/.local/share/kwin/effects/<newid>/` with `contents` symlinked to `effect/contents` and a `metadata.json` whose `Id` is `<newid>`, load that id, and delete it afterwards. Screenshots work: `spectacle -b -n -f -o out.png` captures the overview. Config for a test id lives in group `Effect-<newid>` of `kwinrc`.

## Testing a real Super press
`scripts/vantage-doctor.sh` covers everything after plasmashell. To test the key itself, inject it with `ydotool key 125:1 125:0` and check `qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.activeEffects` for `vantage`. That needs the daemon: `systemctl --user enable --now ydotool.service` (see `CONTRIBUTING.md`). If `ls /run/user/$UID/.ydotool_socket` fails, tell the user to enable it; do not try to work around it with `wtype`, which KWin does not support.
