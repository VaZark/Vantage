# Vantage

**A workspace and application overview for KDE Plasma 6, arranged the way you like.**

See your windows and workspaces at once, search, browse an app grid with folders and launch from
a dock. Every part can sit on any screen edge. Think GNOME's Activities, built from Plasma's own
parts.

| Overview | App grid |
|---|---|
| ![The overview in GNOME's layout: panel, search, workspace strip, windows, dash](screenshots/presets/gnome-overview.png) | ![The app grid with the dash](screenshots/presets/gnome-grid.png) |

The `gnome` preset (`scripts/apply-preset.sh gnome`). Other looks are in the [gallery](docs/gallery.md).

## Features

- **Overview.** All windows at a glance, with workspaces as a carousel of boxes or a thumbnail
  strip. Drag a window onto a workspace, scroll to switch, type to search.
- **App grid.** Scrolling or paged, with folders, favourites first and search by name.
- **Your Super key.** Open the overview first, the grid first, one of them only, or swap between
  them on each press.
- **Dock and panels.** A dock in the overview, a workspace-dots indicator and launcher for your
  panel, and optional scripts for a panel or floating dock.
- **Yours to tweak.** Layout, placement, sizes, transparency and animations are all settings,
  with ready-made looks to start from. More in the [gallery](docs/gallery.md).
- **Native.** A KWin effect plus a small KWin script and a panel applet. Nothing in KDE is
  patched; settings live in System Settings.

## Install

Needs Plasma 6 on Wayland. `main` targets only the latest Plasma release; older releases are not supported. Nothing here needs root, and nothing changes your panels or keys until
you ask.

```
git clone https://github.com/VaZark/Vantage.git
cd Vantage
scripts/install.sh --enable
```

`--enable` switches on the effect and the KWin script (dynamic workspaces, overview on an empty
workspace). Without it the files are only linked.

Log out and in once if KWin was already running. Then press **Meta+Shift+G** for the overview.

### Use the Super key

Vantage Launcher is a Plasma launcher applet, so Plasma's own Super and Alt+F1 reach Vantage
just as they reach Kickoff. `scripts/install.sh` already linked it with the effect; add
**Vantage Launcher** to a panel in place of Kickoff. To go back, put Kickoff on the
panel again.

## Configure

- **System Settings > Workspace Behavior > Desktop Effects > Vantage Overview** has every
  setting, in sections.
- **The Vantage Launcher applet's Configure dialog** has the same options, one page per section
  (installed with the effect).
- **Looks:** `scripts/apply-preset.sh --list`, then `scripts/apply-preset.sh <name>`. Your
  previous values are saved first.

All options, scripts and behaviour: [docs/reference.md](docs/reference.md).

## Upgrade

```
git pull
scripts/upgrade.sh
```

It moves settings saved by an older version to their new names and refreshes the links.

## Uninstall

```
scripts/install.sh --uninstall
```

This removes every link Vantage made. Your settings stay in `~/.config/kwinrc` (groups
`Effect-vantage` and `Script-vantage-script`); delete them to remove those too. If you applied
a dock or panel, run `scripts/apply-dock.sh --restore` first.

## Status

Vantage is young. `main` targets only the latest Plasma release, tested on Plasma 6.8 (Manjaro, Wayland). It uses two QML modules KDE does not
promise to keep stable (`org.kde.kwin.private.effects` and `org.kde.plasma.private.kicker`), so a
Plasma update can break the overview or the grid until Vantage catches up. Pin your Plasma version
if you depend on it. Bug reports and ideas are welcome as issues.

Design decisions are written down in [docs/decisions/](docs/decisions/).

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
