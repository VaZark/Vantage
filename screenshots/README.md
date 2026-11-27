# Screenshots

Rendered by `scripts/shoot.sh` in a throwaway nested KWin with its own D-Bus session and config
(dark colour scheme, dummy Konsole and Dolphin windows, no access to your real session), so
nothing private can end up here.

- `presets/<name>-overview.png` and `-grid.png`: every preset in `presets/` (run
  `scripts/shoot.sh presets`).
- `changes/<name>-before-*.png` / `-after-*.png`: a visual check for a change. For a setting:
  `scripts/shoot.sh change <name> Key=Value ...` (before = defaults, after = with the keys). For
  a change in code: `git stash` or check out the old commit, run `scripts/shoot.sh one
  screenshots/changes/<name>-before`, then the new code and `... <name>-after`.

Commit the images together with the change they validate.
