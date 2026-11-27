# 0010: Per-workspace wallpapers are Vantage's own; syncing them to the desktop is opt-in

Status: accepted

## Context
GNOME's overview shows a different wallpaper per workspace. Plasma keeps wallpapers per activity, not per virtual desktop. `KWinComponents.DesktopBackground` takes `desktop`, but the value is ignored for the image, so every tile showed the same picture. Checked on the live session: one desktop containment (`org.kde.slideshow`, one screen); `d.readConfig("Image")` in `["Wallpaper","org.kde.image","General"]` is empty because the image plugin is not the active one.

## Decision
- **Overview only by default.** Key `WorkspaceWallpapers` (StringList, entry N is workspace N+1, empty = Plasma's wallpaper). `WorkspaceWallpaper.qml` shows the configured image (cropped like Plasma's default fill mode) and falls back to `DesktopBackground`. Tiles use it, and the blurred backdrop follows the current workspace with a 300 ms crossfade. `WorkspaceBackground` Flat/None still win.
- **Optional real-desktop sync.** `WorkspaceWallpaperSync` (default false). The KWin script, on `currentDesktopChanged`, calls plasmashell's `evaluateScript` over D-Bus and rewrites the desktop containment's wallpaper (`wallpaperPlugin`, `writeConfig("Image")`, `reloadConfig()`). It does nothing if the desktop already shows that image. Debounce is single-flight (scripts have no timers): one call in flight, the latest wanted image is applied when its reply arrives.
- **Always undoable.** `scripts/workspace-wallpaper.sh --sync on` first saves the current `<plugin>|<image>` to `~/.local/state/vantage/workspace-wallpaper.original` and into the script group as `WorkspaceWallpaperOriginal`. An empty entry, `--restore` and `--sync off` put it back.

## Findings that shaped the code
- Qt does not render the children of an invisible item, so a hidden composite cannot be a texture source. `WorkspaceWallpaper` stays visible and hides only its leaf items (`asTexture`).
- Switching the plugin from `org.kde.slideshow` to `org.kde.image` and back left the slideshow's own `Image` key pointing at the image that was set. The original image is therefore written back as well as the plugin, and the plugin's own config group is used.
- The script reads only its own group (0003), so `WorkspaceWallpapers` is mirrored there as well as `WorkspaceWallpaperSync`. The CLI writes both. `WorkspaceWallpaperOriginal` exists only in the script schema.

## Alternatives rejected
- Always sync: rewrites the user's real wallpaper config, so it must be a deliberate opt-in.
- Make the effect call plasmashell: the effect has no D-Bus-with-callback API; the script already has `callDBus`.
- Per-desktop wallpaper through Plasma containments: Plasma has no such concept.

## Consequences
- Entries are separated by commas, so paths containing commas are rejected by the CLI.
- With Sync on and a slideshow original, the slideshow resumes only when an empty-entry workspace (or `--restore`) is reached.
- Multi-output: the script sets every desktop containment to the same image; the effect uses the same image per workspace on every output.
