/*
    SPDX-License-Identifier: GPL-2.0-or-later

    The wallpaper texture follows WorkspaceTile.qml, which follows KWin's Overview
    effect (src/plugins/overview/DesktopView.qml, SPDX-FileCopyrightText: 2021
    Vlad Zahorodnii, 2023 Niccolo Venerandi, GPL-2.0-or-later).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// One workspace as a box: rounded wallpaper with the windows of that workspace
// laid out inside by KWin's WindowHeap (via WindowGrid). The windows are not
// clipped to the box, so a dragged window stays visible when it leaves it.
Item {
    id: box

    required property KWinComponents.VirtualDesktop desktop
    required property KWinComponents.WindowModel windowModel
    // False: no window grid (boxes far from the current one stay empty).
    property bool live: true
    property int backgroundMode: Constants.WorkspaceBackground.Wallpaper

    readonly property bool current: KWinComponents.Workspace.currentDesktop === desktop
    // A window of this box is being dragged: the box is raised above its neighbours.
    readonly property bool dragging: gridLoader.item ? gridLoader.item.dragActive : false
    readonly property alias grid: gridLoader
    // Dynamic workspaces: the empty workspace kept at the end gets a "+" (NewWorkspaceHint).
    readonly property bool isNew: effect.configuration.DynamicWorkspaces && windowCount.count === 0
        && KWinComponents.Workspace.desktops.length > 1
        && KWinComponents.Workspace.desktops[KWinComponents.Workspace.desktops.length - 1].id === desktop.id
    Repeater {
        id: windowCount
        model: KWinComponents.WindowFilterModel {
            activity: KWinComponents.Workspace.currentActivity
            desktop: box.desktop
            screenName: targetScreen.name
            windowModel: box.windowModel
            windowType: ~KWinComponents.WindowFilterModel.Dock &
                        ~KWinComponents.WindowFilterModel.Desktop &
                        ~KWinComponents.WindowFilterModel.Notification &
                        ~KWinComponents.WindowFilterModel.CriticalNotification
        }
        delegate: Item {}
    }
    // The frame of the box (border, shadow, rounded corners, dimming) belongs to the overview:
    // it is gone before the overview has closed, so nothing of the box is left around the
    // windows when they land on the desktop, and it only appears once the overview is nearly open.
    readonly property real chrome: Math.max(0, Math.min(1, (effect.progress - 0.6) / 0.4))
    readonly property real radius: Kirigami.Units.cornerRadius * 2 * chrome

    Loader {
        id: wallpaper
        active: box.backgroundMode === Constants.WorkspaceBackground.Wallpaper
        sourceComponent: WorkspaceWallpaper {
            desktop: box.desktop
            width: box.width
            height: box.height
            asTexture: true
        }
    }

    Kirigami.ShadowedTexture {
        anchors.fill: parent
        source: wallpaper.item ? wallpaper.item.texture : null
        color: box.backgroundMode === Constants.WorkspaceBackground.Flat
            ? Qt.lighter(Kirigami.Theme.backgroundColor, 1.4)
            : box.backgroundMode === Constants.WorkspaceBackground.None
                ? Qt.rgba(0, 0, 0, 0.35) : "transparent"
        radius: box.radius
        shadow {
            size: Kirigami.Units.gridUnit * 1.5
            color: Qt.rgba(0, 0, 0, 0.4 * box.chrome)
            yOffset: 3
        }
        border.width: (box.current || drop.containsDrag || hover.hovered ? Kirigami.Units.smallSpacing : 1) * box.chrome
        border.color: drop.containsDrag ? Kirigami.Theme.positiveTextColor
            : box.current ? Kirigami.Theme.highlightColor
            : hover.hovered ? Kirigami.Theme.focusColor
            : Qt.rgba(1, 1, 1, 0.25)
    }

    // Dim the wallpaper a little so window captions stay readable.
    Rectangle {
        anchors.fill: parent
        radius: box.radius
        color: "black"
        opacity: 0.18 * box.chrome
    }

    HoverHandler {
        id: hover
    }

    // Empty space: an off-centre box becomes current, the current one closes
    // the overview (the same as clicking its thumbnail in the strip).
    TapHandler {
        onPressedChanged: if (pressed) { effect.claimTap(); }
        onTapped: {
            if (box.current) {
                effect.deactivate();
            } else {
                KWinComponents.Workspace.currentDesktop = box.desktop;
            }
        }
    }

    NewWorkspaceHint {
        shown: box.isNew
    }

    // The window grid is laid out for the box at its resting size and place, not for the growing
    // box of the open / close animation: otherwise the slots the windows fly to would move
    // while they fly, and the windows would drift sideways before settling.
    property real steadyX: x
    property real steadyY: y
    property real steadyWidth: width
    property real steadyHeight: height

    Loader {
        id: gridLoader
        readonly property real margin: Kirigami.Units.smallSpacing
        x: box.steadyX - box.x + margin
        y: box.steadyY - box.y + margin
        width: box.steadyWidth - 2 * margin
        height: box.steadyHeight - 2 * margin
        active: box.live
        sourceComponent: WindowGrid {
            windowModel: box.windowModel
            desktop: box.desktop
            animated: box.current
        }
    }

    // Dropping a window thumbnail from any box moves that window here.
    DropArea {
        id: drop
        anchors.fill: parent
        keys: ["kwin-window"]
        onDropped: drop => {
            const current = drop.source.desktops;
            // Same workspace: not accepted, so the thumbnail flies back into place.
            if (current.length === 1 && current[0] === box.desktop) {
                return;
            }
            drop.source.desktops = [box.desktop];
            drop.accept();
        }
    }
}
