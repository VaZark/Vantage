# 0032: Settings export and import is a script around existing parts

Status: accepted

## Decision
`scripts/vantage-settings.sh` packs `dump-config.py --current` (all effect keys), the `[Script-vantage-script]` group and `app-folders.json` into one tar.gz, and import feeds them to `apply-preset.sh --file` (which already saves previous values). No new format, no QML. A button in the Tweaks window can call it later.

## Limits
Favourites (KDE activity store) and panel layouts are not included. Round trip checked against a temporary kwinrc; not against the live session.
