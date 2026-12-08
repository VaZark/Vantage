# Contributing to Vantage

Project rules live in [AGENTS.md](AGENTS.md); design calls are in [docs/decisions/](docs/decisions/).

## Before you commit
1. `scripts/lint.sh` (ruff, shfmt, qmllint, 140-column limit).
2. `scripts/test.sh --fast`. `scripts/test.sh` adds the nested-KWin tests.
3. A new option or feature gets a test and a row in `FEATURES.md`. A bug fix gets a regression test that fails without the fix.

## Checking a change in your own session
- `scripts/vantage-doctor.sh` checks the live session. It opens the overview once to prove Super works; `--no-probe` skips that.
- Load the effect in KWin and look at it; `qmllint` alone does not prove it renders.
- Say in the commit or PR what you did not verify.

## Swipe gestures
`scripts/test-gestures.sh` plays 3-finger swipes on a virtual touchpad (needs group `input`, like ydotool below) against a throwaway copy of the effect in your session. Run it after touching the gesture code.

## Sending a real Super key press (ydotool)
The doctor drives Plasma's launcher action through D-Bus, which covers everything after the key reaches plasmashell. To test the key itself, inject a real press with `ydotool`. `wtype` does not work: KWin has no virtual keyboard protocol.

Setup (once; Arch/Manjaro package `ydotool`, which ships a systemd user unit):

```
sudo pacman -S ydotool
systemctl --user enable --now ydotool.service
```

You need to be in the `input` group (it owns `/dev/uinput`); log out and back in after joining it. Check that the daemon is up:

```
systemctl --user status ydotool.service
ls -l /run/user/$UID/.ydotool_socket
```

Press Super (key code 125) and see whether the effect opened:

```
ydotool key 125:1 125:0
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.activeEffects    # lists "vantage" when it is showing
```

With the defaults, repeated presses cycle overview and app grid; close with the overview shortcut or Esc.

The daemon lets any of your processes inject key presses. Stop it when you are done testing:

```
systemctl --user disable --now ydotool.service
```
