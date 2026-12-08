# 0036 Drop the Vantage Power applet

Status: accepted. Reverses the power applet added with 0028's panel looks.

## Decision
- Delete `plasmoid/vantage-power` and its install link. KDE's own **Leave** widget (`org.kde.plasma.lock_logout`) does the same job (lock, log out, sleep, restart, shut down) and is maintained upstream (basic trait 1: reuse before writing).
- `scripts/install.sh` installs the Vantage Launcher (once `--install-plasmoid`, see 0043) and tells the user to add Leave from Edit Mode > Add Widgets.

## Migration
A panel that still holds the old applet shows a "plugin missing" placeholder. Remove it and add Leave. `scripts/install.sh --uninstall` still cleans a leftover link by hand: `rm ~/.local/share/plasma/plasmoids/io.github.vazark.vantage.power`.

## Not verified
Leave's look in the desktop panel look of 0028.
