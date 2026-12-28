# 0045: the workspace box fills the free space

Status: accepted. Supersedes "the box does not make way" in 0041 as the default.

## Context
The box was a fixed share of the whole overview area, so room left by switched-off or small elements stayed empty. The user asked for the overview to reflow into the space there is.

## Decision
- `WorkspaceBoxScaleAuto` (default true) sizes the box from, and centres it in, what the other elements leave, keeping room along the carousel for the neighbours to peek in.
- Off keeps 0041's box: `WorkspaceBoxScale` percent of the whole area.

## Consequences
- The box is no longer centred on the screen when an element or dock takes one side.
- A `WorkspaceBoxScale` set earlier has no effect until `WorkspaceBoxScaleAuto` is off. No migration, as with the other `Auto` switches.
