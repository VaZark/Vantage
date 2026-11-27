# Screenshots

Rendered in a throwaway nested KWin with its own D-Bus session and config (dark colour scheme, dummy
Konsole and Dolphin windows, its own Plasma shell with the Vantage top bar), so nothing private
can end up here. The nested session starts from the Vantage settings of the real session (never
wallpaper paths or the folders file) and a preset then changes only the keys it names.

- `presets/<name>-overview.png` and `-grid.png`: one image per view a preset changes. The line
  `# shots: overview | grid | both | none` at the top of a preset says which view to capture.
- The harness itself is a developer-only script and is not part of the repository.
- `presets/folders-grid.png`: the grid with an open folder. Input cannot be sent into the nested session, so it is taken from a throwaway copy of the effect whose grid opens its first folder by itself (the repository code is not changed). The folder is a copy of the "Dev Tools" folder of the real folders file, nothing else of that file is read.
