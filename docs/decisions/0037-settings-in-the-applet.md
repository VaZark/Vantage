# 0037: Settings live in the launcher applet, the Tweaks window is removed

Status: accepted. Supersedes 0009.

## Context
Vantage had two settings windows built from the same data: the Vantage page in Desktop Effects
(generated `config.ui`, ADR 0025) and a PySide6/Kirigami window, Vantage Tweaks (ADR 0009). The
applet's Configure dialog could only open neither, because KWin builds an effect's own page only
inside the Desktop Effects window (checked: `kcmshell6` has no module for it and ignores an effect id).

## Decision
- The applet's Configure dialog holds every overview setting, one page per section of `settings/groups.json`,
  plus a "Reset and dock" page. Each page reads `settings/vantage_config.py sections-json`, the data that
  generates the Desktop Effects page, and writes with `vantage_config.py set`, so sections, labels, ranges
  and Automatic switches match. The pages find the helper through the installed applet link.
- The Tweaks window and its menu entry are removed. Every feature it had has a home: settings (section pages),
  Reset all with a preset and Apply dock (the "Reset and dock" page), export and import (`scripts/vantage-settings.sh`).
- `vantage_config.py` and `groups.json` moved from `tweaks/` to `settings/` first.

## Consequences
- The applet pages need the applet, which `scripts/install.sh` installs (decision 0043) (they run the helper from the repository), and the Desktop Effects page stays the one that works without the applet.
- The per-workspace wallpaper list was only ever edited in the config file; it still is.
- `~/.local/share/applications/vantage-tweaks.desktop` written by the old `--install-tweaks` is left behind; delete it by hand.
