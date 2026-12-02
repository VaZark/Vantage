# 0042: topics are squash merged

Status: accepted

## Context
Topics were merged with `--no-ff`, keeping every working step on `main`. Designs that changed along the way (0041) left commits that undid each other, and the history had to be rewritten by hand to read well.

## Decision
Each topic branch becomes a single commit on `main` (`git merge --squash`). Commits not yet pushed, merged or direct, may be regrouped the same way: one commit per common goal. Pushed history stays as it is.

## Consequences
- `main` reads as one entry per topic, and each entry is what was tested.
- The working steps are only on the branch, and are gone when it is deleted.
- A bisect stops at the topic, not at the step inside it; that is why topics stay small.
