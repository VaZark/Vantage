# 0044: an open folder replaces the app grid

Status: accepted. Supersedes the popup parts of 0015, 0021 and 0031. Amended by 0046 (how an app leaves a folder).

## Context
The folder popup had its own geometry, blur, keyboard handling and four settings, next to a grid that already does all of that. The user asked for a folder to take the grid's place, with a header and Back.

## Decision
- An open folder is the app grid showing the folder's apps, under a Back button and the folder's name. Columns, icon size, paging, scrolling and keys are the grid's.
- There is deliberately no option to get the popup back: the user chose one behaviour over two to maintain.
- `GridFolderWidth`, `GridFolderColumns`, `GridFolderDim` and `GridFolderOpacity` are removed. Old exports that name them leave unused `kwinrc` entries.
- An app leaves a folder by being dropped on the header. A drop anywhere else never removes it.

## Consequences
- Folder storage and `GridFolders` / `GridFoldersFile` are unchanged.
- A folder has fewer rows than the top level by the height of its header.
