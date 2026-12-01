---
name: vantage-code-style
description: Code style for Vantage QML, KWin-script JS, shell and Python, plus the lint commands. Use before writing or editing any file under effect/, script/ or scripts/, and before committing.
---

# Vantage code style
Source of truth: `AGENTS.md` (Code style) and `docs/decisions/0034-linting-and-formatting.md`. If they change, update this skill.

## QML (`effect/`)
- 4-space indent, 140 columns max. One component per file, PascalCase file name.
- Order inside an item: `id`, properties, signals/handlers, child items.
- Split long expressions into named properties instead of wrapping them.
- Read settings only through `effect.configuration.<Key>`. No hard-coded behaviour (see skill `vantage-config-keys`).
- Reusing upstream KWin QML: keep the GPL-2.0-or-later header and add an attribution line.

## KWin script JS (`script/`)
- `"use strict"` first. `const`/`let`, never `var`. No globals beyond the KWin script API.
- 140 columns max.

## Shell (`scripts/*.sh`)
- `#!/usr/bin/env bash`, then `set -euo pipefail`.
- `shfmt -i 4 -ci`, shellcheck clean. Quote every expansion.

## Python (`scripts/*.py`)
- `ruff check` and `ruff format`, 120 columns.
- Never hand-edit generated files (`.ui`, `main.xml` outputs). Change the schema or `settings/groups.json`, then run `scripts/gen-config-ui.py`.

## Comments (all languages)
- Explain why, never restate the code in plain words.
- Comment only material information: complex logic, a decision where another approach was possible (explain it in the comment; link `docs/decisions/NNNN-*.md` only if it is a project-level decision, never create one for local logic), an intentional shortcut or limitation, a Plasma/KWin quirk or business rule the code cannot show.
- A comment that paraphrases the next line is deleted, or the code is renamed so it is not needed. No commented-out code.

## Guiding principle: the Zen of Python
Applies to every language here. In short: simple over complex, flat over nested, explicit over implicit, readability counts, errors never pass silently, in ambiguity do not guess, and there should be preferably one obvious way to do it. Practicality beats purity. This sits beside basic trait 1 (reuse before writing) in `AGENTS.md`.

## Naming
- Config keys and enum choices: UpperCamelCase.
- Branches: `feat|fix|docs|spike/<topic>`.

## Before committing
1. `scripts/lint.sh`
2. `scripts/test.sh --fast`
3. Say what was not verified in a live session.
