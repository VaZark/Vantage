---
name: vantage-commit-style
description: Commit, branch and worktree conventions for Vantage so a reviewer can follow history. Use before committing, branching or opening a PR.
---

# Commit style
- Conventional prefix: `feat|fix|docs|chore|refactor|spike|build(scope): summary` (imperative, ≤72 chars). Scopes: `effect`, `script`, `docs`, `repo`.
- One logical change per commit: schema and the code that reads it go together; unrelated formatting does not.
- Commits on a topic branch are working steps; `main` gets them as one commit (below), so keep a branch to one topic.
- Body explains why, not what. Link the decision doc if one exists.
- End with the attribution line the harness provides.

# Branches and worktrees
- `main` stays installable. Topic branches: `feat/`, `fix/`, `docs/`, `spike/`.
- Parallel work: `git worktree add ../vantage-wt/<topic> -b feat/<topic>`; remove with `git worktree remove` after merge.
- Merge to main by squashing, one commit per topic: `git switch main && git merge --squash <branch> && git commit`. See `docs/decisions/0042-squash-merge.md`.
- Write that commit's message for the topic as a whole (same format as above; `!` if any step was breaking), not as the list git prefills: what changed and why, and what was verified. Leave out detours the branch took back.
- Run `scripts/test.sh --fast` on the squashed result before committing it.
- A squashed branch does not count as merged, so remove it with `git branch -D` once `git diff --quiet main <branch>` shows nothing left on it (holds until `main` moves on).
- Never force-push, and never rewrite commits that are already on `origin/main`.

# Tidying local history
- Commits not yet pushed, merged or direct, may be modified: reorganise and squash them into logical groups, one commit per common goal. Fold fixes, follow-ups and reversals into the goal they serve; keep unrelated goals apart.
- First tag the old tip `backup/<name>`. Build the new history in a worktree, not in the checkout the live install links to.
- Before moving `main`: every new commit passes `scripts/test.sh --fast`, and the final tree equals the old one apart from changes you meant to add (`git diff backup/<name> <new tip>`).

# Review aids
- Each topic ends with a short entry in `docs/decisions/` only when a project-level call was made. Local logic gets a code comment instead.
- Say in the commit body or PR what was verified (qmllint, loaded in KWin, tested manually) and what was not.

- Before committing a change to a feature, option or script: `FEATURES.md` row updated (see AGENTS.md).
