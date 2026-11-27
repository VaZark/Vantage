# Gnomify

A configurable GNOME/COSMIC-style overview and flow engine for KDE Plasma 6 (KWin, Wayland). Target: Plasma/KWin 6.8.x on Manjaro.

## Basic traits (apply to every change)
1. **Reuse before writing.** Prefer native Plasma/KWin parts (panels, KRunner/Milou, `WindowHeap`, `WindowThumbnail`, `plasma-drawer`) over new code. Copy from upstream KWin QML only with attribution in the file header, and keep licence headers (GPL-2.0-or-later).
2. **Lowest tier that works.** Tier 1 = QML `SceneEffect` + KWin script, no fork. Tier 2 = out-of-tree C++ effect, then a KWin patch series. Escalate only for a documented reason in `docs/decisions/`.
3. **Everything is configurable.** No hard-coded behaviour. Each option is a key in `effect/contents/config/main.xml`, has a default, and appears in the README option table. See skill `gnomify-config-keys`.
4. **Small, reviewable commits** on topic branches. See skill `gnomify-commit-style`.
5. **Verify in the real session.** QML changes are checked with `qmllint` and by loading the effect in KWin. See skill `kwin-effect-dev`. Say what was not verified.
6. **The user is not a Plasma dev.** Make technical calls, record them in `docs/decisions/NNNN-title.md`, and report plainly.

## Layout
```
effect/    KWin/Effect package (QML SceneEffect)
script/    KWin script (JS): empty-workspace trigger, focus-or-raise
helper/    optional Super tap/double-tap helper
docs/      decisions/ and notes
scripts/   install.sh, dev helpers
```

## Code style
- QML: 4-space indent, `id` first then properties, then signals/handlers, then children. One component per file, PascalCase file names.
- JS (KWin script): `"use strict"`, `const`/`let`, no globals beyond the script API.
- Shell: `set -euo pipefail`, shellcheck clean.
- Config keys: UpperCamelCase (KWin/KConfigXT convention). Enum choices: UpperCamelCase.

## Branches
`main` is always installable. Work on `feat/<topic>`, `fix/<topic>`, `docs/<topic>`, `spike/<topic>`. Use git worktrees under `../gnomify-wt/<branch>` for parallel work. Merge with `--no-ff` so each topic stays a visible group.
