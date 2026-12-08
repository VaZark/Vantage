# 0043: one install for effect, script and launcher

Status: accepted

## Context
`scripts/install.sh` linked the effect and the script; the Vantage Launcher applet needed a second command (`--install-plasmoid`). The applet carries Super and Alt+F1 (0029) and the settings pages (0037), so a user without it had half a product and no hint why.

## Decision
- `scripts/install.sh` links the effect, the script and the applet; `--uninstall` removes all three.
- `--install-plasmoid` is removed. Only `scripts/upgrade.sh` and the docs used it, and upgrade now relies on the plain install.
- After install the script still tells the user to add the widget to a panel (and KDE's Leave widget for a power menu): a script cannot place a widget in the user's panels.

## Consequences
- An upgrade also links the launcher for users who had not installed it. It does nothing until it is on a panel.
