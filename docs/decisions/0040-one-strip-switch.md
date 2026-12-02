# 0040: One switch for the thumbnail strip

Status: accepted (amends 0018)

## Context
Two settings decided whether the strip showed: `ShowWorkspaces` and `ShowStripWithBoxes`. With the workspace boxes on and the second one off (the default), ticking `ShowWorkspaces` did nothing. With a manual thumbnail size, `ShowStripWithBoxes` did nothing.

## Decisions
- **`ShowWorkspaces` alone shows or hides the strip.** `ShowStripWithBoxes` is removed. `WorkspaceThumbnailScale` 0 still hides it, as a size.
- **The default stays `ShowWorkspaces=true`, so the default look gains the small strip next to the boxes.** Defaulting to false would instead have removed the strip from everyone who had turned the boxes off and never touched the checkbox. This reverses the last update in 0018.
- **No migration.** A stored `ShowStripWithBoxes` is ignored. A stored `ShowWorkspaces=false` keeps the strip hidden.
