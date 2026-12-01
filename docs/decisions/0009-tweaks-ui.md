# 0009: Tweaks UI is a QML window generated from the schema

Status: superseded by 0037 (the Tweaks window was removed; the schema reading and grouping live on in `settings/`)

## Context
The user wants a configurable interface. Options change often (other branches add keys to `effect/contents/config/main.xml`), so the UI must not hardcode them.

## Decision
- `tweaks/vantage_config.py` parses the KConfigXT schema at runtime (label, Bool/Int/Enum, `<choices>`, `<min>/<max>`, default), reads values with `kreadconfig6`, writes with `kwriteconfig6`. Resetting a key deletes it, so the schema default applies.
- Grouping: `tweaks/groups.json` maps key-name prefixes to groups; unmatched keys land in "Other", so new keys always appear.
- Writes go to `[Effect-vantage]`; keys present in `script/contents/config/main.xml` are also written to `[Script-vantage-script]` (decision 0003). Then `org.kde.kwin.Effects.reconfigureEffect vantage`, plus `/KWin reconfigure` when a script key changed.
- UI: `tweaks/qml/Main.qml`, Kirigami + QtQuick.Controls, hosted by `tweaks/vantage-tweaks`, a ~80-line PySide6 script that exposes a bridge object to QML.
- Dock: the window only shows `apply-dock.sh --dry-run`; applying needs a second confirm dialog and passes `--backup`. Super takeover calls `super-takeover.py status|take|restore` behind a confirm.
- Test hook: `VANTAGE_KWINRC=<file>` redirects all reads/writes and skips the KWin reload.

## Alternatives rejected
- Pure-QML KCM for `kcmshell6`: Plasma 6 KCM discovery needs a C++ plugin (or a KPackage KCM that we could not rely on without C++); the QML-only part still cannot write kwinrc or run scripts. A real KCM is a later tier-2 step.
- `org.kde.config` QML types: bound to a C++-created KConfigXT object; no way to create one from an arbitrary XML in plain QML.
- Plain `qml6` runner: no process execution or file writes from QML, so it would need a server bridge anyway.

## Consequences
Needs `pyside6` (python-pyside6 on Manjaro). Changes made while the window is open from outside are only seen after the next UI action. The UI is not a System Settings page.
