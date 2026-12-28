---
name: vantage-config-keys
description: Rules for Vantage configuration keys (KConfigXT main.xml). Use when adding, renaming or documenting any option.
---

# Config key rules
- Single source of truth: `effect/contents/config/main.xml`. QML reads values via `effect.configuration.<key>` / `KWin.Effect` config.
- Group `Effect-vantage` in `kwinrc`. Keys UpperCamelCase (KWin convention, as in the Cube effect), enum choices UpperCamelCase in `<choices>`.
- Every key needs a default, a `<label>`, and a row in the option table of docs/reference.md. Add them in the same commit as the code.
- Also update the row in `FEATURES.md` (feature, options, GUI section) in the same commit.
- Renames need a migration note in `docs/decisions/`.

# Where the keys are listed
`effect/contents/config/main.xml` (types, defaults, choices) and the option table in `docs/reference.md`.
There is no copy here: it went stale.
