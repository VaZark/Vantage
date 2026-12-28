# Vantage

A configurable workspace and application overview for KDE Plasma 6 (KWin, Wayland): window overview, workspace boxes or thumbnails, search, app grid with folders, and a dock, with each overview element and the dock on any edge, horizontal or vertical workspaces, and presets for popular desktops. Target: Plasma/KWin 6.8.x on Manjaro.

How to lint, test and check a change in a live session: see `CONTRIBUTING.md`. `CLAUDE.md` only imports this file; edit rules here.

## Basic traits (apply to every change)
1. **Reuse before writing.** Prefer native Plasma/KWin parts (panels, KRunner/Milou, `WindowHeap`, `WindowThumbnail`, `plasma-drawer`) over new code. Copy from upstream KWin QML only with attribution in the file header, and keep licence headers (GPL-2.0-or-later).
2. **Lowest tier that works.** Tier 1 = QML `SceneEffect` + KWin script, no fork. Tier 2 = out-of-tree C++ effect, then a KWin patch series. Escalate only for a documented reason in `docs/decisions/`.
3. **Everything is configurable.** No hard-coded behaviour. Each option is a key in `effect/contents/config/main.xml`, has a default, and appears in the option table of `docs/reference.md`. See skill `vantage-config-keys`.
4. **Small, reviewable topics:** one branch each, one commit each on `main`. See skill `vantage-commit-style`.
5. **Test it.** Run `scripts/test.sh --fast` before committing (`scripts/test.sh` adds the nested-KWin tests). A new option or feature gets a test and a row in `FEATURES.md`; a bug fix gets a regression test that fails without the fix. See `docs/decisions/0035-tests.md`.
6. **Verify in the real session.** QML changes are checked with `qmllint` and by loading the effect in KWin. See skill `kwin-effect-dev`. Say what was not verified.
7. **The user is not a Plasma dev.** Make technical calls and report plainly. Record project-level calls in `docs/decisions/NNNN-title.md`; explain local ones in a code comment, not a decision doc.

## Keeping FEATURES.md current
`FEATURES.md` is the feature table (Feature | Options | GUI section). Any change that adds, renames, removes or moves a feature, option, script or CLI command must update its row in the same commit, next to `docs/reference.md` and `main.xml`. Agents: check it before you finish a task.

## Layout
```
effect/    KWin/Effect package (QML SceneEffect)
script/    KWin script (JS): empty-workspace trigger, focus-or-raise
plasmoid/  Vantage Launcher panel applet
settings/  setting groups and labels, shared by System Settings and the applet
presets/   settings files for apply-preset.sh
tests/     unit, QML and nested-KWin tests
docs/      decisions/ and notes
scripts/   install.sh, upgrade.sh, apply-* (user scripts); dev-only helpers are gitignored
```

## Code style
- QML: 4-space indent, `id` first then properties, then signals/handlers, then children. One component per file, PascalCase file names.
- JS (KWin script): `"use strict"`, `const`/`let`, no globals beyond the script API.
- Shell: `set -euo pipefail`, shellcheck and shfmt clean. Run `scripts/lint.sh` before committing (ruff, qmllint, 140-column limit; see `docs/decisions/0034-linting-and-formatting.md`).
- Comments explain why, never restate the code: complex logic, a decision where another approach was possible, an intentional shortcut, a business rule. No commented-out code.
- Guiding principle: the Zen of Python (simple over complex, flat over nested, explicit over implicit, readability counts, preferably one obvious way to do it). Full rules: skill `vantage-code-style`.
- Config keys: UpperCamelCase (KWin/KConfigXT convention). Enum choices: UpperCamelCase.

## Branches
`main` is always installable. Work on `feat/<topic>`, `fix/<topic>`, `docs/<topic>`, `spike/<topic>`. Use git worktrees under `../vantage-wt/<branch>` for parallel work. Squash merge, so each topic is one commit on `main`; commits not yet pushed may be regrouped by common goal.
