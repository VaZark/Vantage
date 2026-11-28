# 0006: Own bare Super through kglobalaccel, not a helper daemon

Status: superseded by 0029 (native launcher activation). Supersedes 0002.

## Context
0002 planned a D-Bus helper called from kwinrc `[ModifierOnlyShortcuts]`. Testing on this machine showed Plasma does not use that hook: `~/.config/kglobalshortcutsrc` binds bare Meta to plasmashell's "activate application launcher" (`Meta` and `Alt+F1`). With the `ModifierOnlyShortcuts` value pointed at the helper, a Super press still opened the launcher and the helper was never called (no `SuperPressed` on the bus).

## Decision
- Remove only the bare `Meta` key from that kglobalaccel action (`scripts/super-takeover.py take`; Alt+F1 stays). The original keys are backed up to `~/.local/state/vantage/launcher-keys.json` and put back by `restore`.
- Bind bare `Meta` with a normal QML `ShortcutHandler` in the effect (`VantageSuper`). Tested: with the launcher off Meta, the handler fired on two injected Super presses.
- State-based instead of timer-based: Super while closed runs `SuperTapAction`; Super while the overview is open runs `SuperDoubleAction` (default: app grid). No timeout, no extra latency.
- The helper daemon, its unit files and the `SuperTapWindowMs` key are deleted.

## Consequences
- No extra process. Takeover is opt-in (`scripts/install.sh --enable-super`) and reversible.
- `kglobalaccel` is also what System Settings edits, so the user can undo it there.
- Until the app grid exists, the second press just closes the overview.

## Not verified
- A full open-then-second-press cycle with the final effect: a parallel agent's own effect was on screen during my run, so those screenshots were inconclusive.
- Multi-monitor and key repeat behaviour.
