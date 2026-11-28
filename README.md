# Vantage

A workspace and application overview for **KDE Plasma 6** (KWin, Wayland) that you can arrange the way you like. See all your windows and workspaces at once, search, open an application grid with folders, and launch from a dock, with every part placeable on any screen edge.

![The overview: workspace boxes, search, dock and a top panel](screenshots/presets/workspace-boxes-overview.png)

## What it does

- **Overview.** All windows at a glance, with your workspaces as a carousel of boxes or as a thumbnail strip, each with its own wallpaper if you like. Drag a window onto a workspace to move it, scroll to change workspace, type to search.
- **Application grid.** Your apps in a scrolling or paged grid, with folders (drag one app onto another), favourites first if you want, and search by name or description.
- **A flow that fits you.** Super can open the overview first, the grid first, only one of them, or swap between them. Each press is yours to define.
- **Dock and panels.** A dock inside the overview, a workspace-dots indicator for your panel, and optional helper scripts that set up a top bar or a floating dock (never run unless you ask).
- **Looks.** Layout, placement, sizes, transparency, animation style and speed are all settings, with ready-made looks to start from.
- **Native.** It is a KWin effect plus a small KWin script, a panel applet and settings pages in System Settings. Nothing in KDE is patched or forked: it uses only native features, reusing KWin's own window layout and thumbnails, Plasma's app list and favourites, KRunner search, Kirigami and System Settings, and writes its settings to the standard KDE config.

## Other arrangements

Every element can sit on any edge, so the same pieces make quite different overviews. Each picture shows the view its settings change; the looks are in `presets/`.

| Dash left, thumbnails right | Thumbnails on top, windows below |
|---|---|
| ![](screenshots/presets/side-dash-and-strip-overview.png) | ![](screenshots/presets/strip-and-windows-overview.png) |
| **Thumbnails at the bottom, dock on the left** | **Windows only, no workspaces or dock** |
| ![](screenshots/presets/strip-bottom-dock-left-overview.png) | ![](screenshots/presets/windows-only-no-dock-overview.png) |
| **Workspace dots instead of thumbnails** | **Flat windows with a dock below** |
| ![](screenshots/presets/workspace-dots-overview.png) | ![](screenshots/presets/flat-windows-overview.png) |

### Application grid

| Paged grid, dock on the right | Scrolling library |
|---|---|
| ![](screenshots/presets/dock-right-pages-grid.png) | ![](screenshots/presets/flat-windows-grid.png) |
| **Workspace thumbnails in the grid** | **An open folder** (drag one app onto another to make one) |
| ![](screenshots/presets/grid-with-workspaces-grid.png) | ![](screenshots/presets/folders-grid.png) |

## Install

Needs Plasma 6.x on Wayland. Install only links files into your home folder; it does not need root and does not change your panels or keys.

```
git clone git@github.com:VaZark/Vantage.git
cd Vantage
scripts/install.sh
kwriteconfig6 --file kwinrc --group Plugins --key vantageEnabled true
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect vantage
```

Log out and in once if KWin was running before the first install. Toggle the overview with **Meta+Shift+G**, or use the Super key (see below).

## Configure

- **System Settings > Workspace Behavior > Desktop Effects > Vantage Overview** (the settings button next to it) has every setting, in sections.
- **Vantage Tweaks** is a standalone settings window with the same options (`scripts/install.sh --install-tweaks` adds it to the application menu; needs `python-pyside6`).
- **Looks** to start from: `scripts/apply-preset.sh --list`, then `scripts/apply-preset.sh <name>`. Your previous values are saved first, and that backup is itself a look you can go back to.

Every option, script and behaviour is described in [docs/reference.md](docs/reference.md).

## Using the Super key

Vantage Launcher is a Plasma launcher applet, so Plasma's own Super, Alt+F1 and panel click reach Vantage:

```
scripts/install.sh --install-launcher   # then: right-click Kickoff > Show Alternatives > Vantage Launcher
```

To go back, switch the panel to Kickoff again. Upgrading from the old Super takeover: `scripts/install.sh` runs a one-time migration that gives Super back to Plasma.

## Optional extras

All opt-in, all reversible, all with a dry run:

```
scripts/install.sh --install-plasmoid   # the workspace-dots applet, to add to a panel yourself
scripts/install.sh --install-tweaks     # Vantage Tweaks in the application menu
scripts/apply-dock.sh --dry-run         # shows what a dock/panel change would do, changes nothing
scripts/apply-topbar.sh --dry-run       # same for the slim top bar
```

Panel changes make a backup first (`--backup`) and can be undone with `--restore`.

## Uninstall

```
scripts/install.sh --uninstall
```

This gives Super back to the Plasma launcher and removes every link Vantage made. Your settings stay in `~/.config/kwinrc` (groups `Effect-vantage` and `Script-vantage-script`); delete those groups to remove them too. If you applied a dock or top bar, run `scripts/apply-dock.sh --restore` first.

## More

[docs/reference.md](docs/reference.md) (all options) · [docs/decisions/](docs/decisions/) (why things are the way they are) · `CLAUDE.md` (project rules) · GPL-2.0-or-later.

> **Warning: private APIs.** Vantage relies on a few QML modules that KDE does not promise to keep stable: `org.kde.kwin.private.effects` (the window layout and desktop background KWin's own Overview uses) and `org.kde.plasma.private.kicker` (the application list and favourites). A Plasma update can change or remove them and break the overview or the grid until Vantage is updated. Tested on Plasma 6.8; pin your Plasma version if you depend on it.
