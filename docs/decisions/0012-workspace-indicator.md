# 0012 Workspace indicator: replicate GNOME's behaviour in our own code

Status: accepted

## Context
GNOME Shell shows workspaces as dots, with a pill for the current one. We want that in the overview and in the panel.

## Decision
- Write the indicator from scratch. No third-party plasmoid code is copied or vendored (an earlier idea to vendor Pager Dots was dropped), so there is no extra licence to track or resync.
- `effect/contents/ui/WorkspaceDots.qml` draws it from `KWinComponents.Workspace.desktops`. The pill morphs because each dot animates its own length. Key `ShowWorkspaceDots` (default true).
- `plasmoid/vantage-launcher/` (Id `io.github.vazark.vantage.launcher`, renamed from vantage-workspace-indicator in 0029) draws the same thing in a panel with `org.kde.taskmanager` `VirtualDesktopInfo`, switching via KWin D-Bus. A plasmoid cannot import the effect's QML, so the ~40 drawing lines are duplicated on purpose; keep them alike.
- `scripts/install.sh --install-plasmoid` only symlinks the applet. Adding it to a panel is the user's choice.

## Consequences
Both are GPL-2.0-or-later. Dots exist only for existing workspaces, so dynamic workspace counts just work.
