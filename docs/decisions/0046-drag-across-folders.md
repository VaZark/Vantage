# 0046: a drag can cross folder boundaries

Status: accepted. Amends 0044 (how an app leaves a folder).

## Context
A dragged icon could only leave a folder through its header, and could not be placed inside another folder. The user asked for holding it over Back or over a folder to switch views with the drag still going.

## Decision
- Holding a dragged icon on the header goes back; holding an app on the middle of a folder opens it (`GridDragFolderDelay`).
- After a hold switched the view, the icon must move before anything else is held open; released in place it goes into the folder that opened, or leaves the folder that closed. The header and the first row share the same space.
- Only a drop changes anything. An app leaves its folder by being dropped on the header, in the grid above, or in another folder. A drop that nothing takes changes nothing.

## Consequences
- The drag is followed by `FolderLayer`, not by the cell that started it, which the swap destroys.
- Placing an app from outside into a folder gives that folder its own order, like dragging inside it.
