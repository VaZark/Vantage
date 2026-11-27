# 0003: The KWin script keeps its own config group

Status: accepted

## Context
`readConfig()` in a KWin script reads kwinrc group `[Script-<Id>]`, here `[Script-gnomify-script]`. It cannot read `[Effect-gnomify]`. The two script-driven options (`EmptyWorkspaceOverview`, `OneWindowPerApp`) are defined in `effect/contents/config/main.xml`.

## Decision
Mirror those two keys, with identical names and defaults, in `script/contents/config/main.xml`. The effect schema stays the canonical definition and the README table lists them once. The script reads its own group.

Set values with:
```
kwriteconfig6 --file kwinrc --group Script-gnomify-script --key OneWindowPerApp true
qdbus6 org.kde.KWin /KWin reconfigure
```

## Alternatives rejected
- Read `[Effect-gnomify]` over D-Bus from the script: no synchronous call exists in the script API, and it adds a moving part.
- Move the keys out of the effect schema: breaks the single-source rule.

## Consequences
Two places hold these keys; a later settings UI should write both. Renaming a key means editing both schemas.
