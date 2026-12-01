---
name: vantage-commit-style
description: Commit, branch and worktree conventions for Vantage so a reviewer can follow history. Use before committing, branching or opening a PR.
---

# Commit style
- Conventional prefix: `feat|fix|docs|chore|refactor|spike|build(scope): summary` (imperative, ≤72 chars). Scopes: `effect`, `script`, `docs`, `repo`.
- One logical change per commit: schema and the code that reads it go together; unrelated formatting does not.
- Order a branch so each commit builds and installs: scaffolding, then schema, then UI, then behaviour, then docs.
- Body explains why, not what. Link the decision doc if one exists.
- End with the attribution line the harness provides.

# Branches and worktrees
- `main` stays installable. Topic branches: `feat/`, `fix/`, `docs/`, `spike/`.
- Parallel work: `git worktree add ../vantage-wt/<topic> -b feat/<topic>`; remove with `git worktree remove` after merge.
- Merge to main with `git merge --no-ff` so each topic is one visible group in `git log --graph`.
- Never force-push or rewrite `main`.

# Review aids
- Each topic ends with a short entry in `docs/decisions/` only when a project-level call was made. Local logic gets a code comment instead.
- Say in the commit body or PR what was verified (qmllint, loaded in KWin, tested manually) and what was not.

- Before committing a change to a feature, option or script: `FEATURES.md` row updated (see AGENTS.md).
