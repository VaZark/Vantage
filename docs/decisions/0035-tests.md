# 0035: Tests

Status: accepted

## Decision
`scripts/test.sh` runs three layers, all against throwaway config and state:
- **Unit** (`tests/unit`, stdlib `unittest`, seconds): the schema (`main.xml`) is complete, valid and in step with `docs/reference.md`, `tweaks/groups.json`, the generated `config.ui` pages, `constants.js` enums, the QML that reads each key and `FEATURES.md`; presets are valid; `vantage_config.py`, `vantage-settings.sh`, `apply-preset.sh` and `install.sh --enable` behave, including reset and its backup; no tracked script needs a gitignored file (this found `dump-config.py` and `gen-config-ui.py`, which are now tracked).
- **QML** (`tests/qml`, `qmltestrunner`, offscreen): the pure logic (transition maths, folder store).
- **Integration** (`tests/integration`, nested `kwin_wayland --virtual` with its own D-Bus session): the effect loads without QML errors, opens and closes through every shortcut, the Super flows, the Meta chain through the launcher applet, a reload, settings taking effect, the KWin script.

## Why this shape
KWin's own tests drive a virtual-backend compositor over D-Bus; Qt Quick Test (`TestCase`, `when: windowShown`, `-platform offscreen`) covers QML logic. The real session is never used: the failures that prompted this (effect loaded with no view, two launchers fighting for Meta) are reproduced in the nested one.

## Regression rule
Every bug fix adds a test that fails without it. Every option or feature adds its tests in the same commit as its row in `FEATURES.md` (the unit tests fail if an option is missing there).

`scripts/vantage-doctor.sh` is the read-only check of the real session (effect loaded, shortcuts registered, exactly one launcher on the panels, script on); its logic is unit tested with canned answers, and the integration tests include the Meta chain through a real nested Plasma shell with the Vantage Launcher applet.

## Not covered
Physical key presses and pointer clicks (injected through D-Bus calls to the same shortcuts instead), Plasma 6.7.x behaviour, panels of the real session (`scripts/vantage-doctor.sh` checks those read-only).

## Touchpad gestures (manual, live session)
The nested KWin has no touchpad, so `scripts/test-gestures.sh` is not part of `scripts/test.sh`. It creates a virtual multitouch touchpad through `/dev/uinput` (`tests/hardware/vtouchpad.py`, needs group `input`), which libinput turns into real swipe gestures, and checks open/close through KWin's active-effect list. It loads a throwaway copy of the effect and steps your own Vantage aside while it runs. Run it after changing the gesture code in `main.qml`.
