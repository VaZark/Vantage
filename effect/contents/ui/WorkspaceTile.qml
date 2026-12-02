/*
    SPDX-License-Identifier: GPL-2.0-or-later

    The wallpaper texture follows KWin's Overview effect, the window cells KWin's
    WindowHeapDelegate (src/plugins/overview/Main.qml and DesktopView.qml,
    SPDX-FileCopyrightText: 2021 Vlad Zahorodnii, 2023 Niccolo Venerandi, GPL-2.0-or-later).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents
import org.kde.kwin.private.effects

import "constants.js" as Constants

// One workspace thumbnail: backdrop plus a few of its windows, arranged like the big overview.
Item {
    id: tile

    required property KWinComponents.VirtualDesktop desktop
    required property KWinComponents.WindowModel windowModel
    property int backgroundMode: Constants.WorkspaceBackground.Wallpaper
    property int miniWindows: 4
    property real radius: Kirigami.Units.cornerRadius
    property int labelMode: Constants.WorkspaceThumbnailLabels.None
    property bool closeButton: false
    property int desktopCount: 1

    readonly property bool current: KWinComponents.Workspace.currentDesktop === desktop
    // Any window on this desktop (minimized included) keeps it from being removed.
    readonly property bool empty: previews.count === 0
    readonly property real screenScale: width / targetScreen.geometry.width

    Loader {
        id: wallpaper
        active: tile.backgroundMode === Constants.WorkspaceBackground.Wallpaper
        sourceComponent: WorkspaceWallpaper {
            desktop: tile.desktop
            width: tile.width
            height: tile.height
            asTexture: true
        }
    }

    Kirigami.ShadowedTexture {
        anchors.fill: parent
        source: wallpaper.item ? wallpaper.item.texture : null
        color: tile.backgroundMode === Constants.WorkspaceBackground.Flat
            ? Qt.lighter(Kirigami.Theme.backgroundColor, 1.4) : "transparent"
        radius: tile.radius
        shadow {
            size: Kirigami.Units.gridUnit
            color: Qt.rgba(0, 0, 0, 0.3)
            yOffset: 2
        }
        border.width: tile.current || hover.hovered ? Kirigami.Units.smallSpacing : 0
        border.color: hover.hovered ? Kirigami.Theme.focusColor : Kirigami.Theme.highlightColor
    }

    // The windows are arranged by KWin's own expo layout, as in the workspace boxes and the window
    // grid, so they never reach outside the tile. It runs at screen size and is scaled down as a
    // block, which keeps the arrangement a miniature of the big one.
    Item {
        visible: tile.miniWindows > 0
        width: targetScreen.geometry.width
        height: targetScreen.geometry.height
        scale: tile.screenScale
        transformOrigin: Item.TopLeft

        ExpoLayout {
            id: expo
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing * 2
            placementMode: width >= height ? ExpoLayout.Rows : ExpoLayout.Columns

            Repeater {
                id: previews
                model: DesktopWindows {
                    desktop: tile.desktop
                    windowModel: tile.windowModel
                }

                ExpoCell {
                    id: cell
                    required property int index
                    required property KWinComponents.Window window
                    readonly property bool wanted: index < tile.miniWindows

                    layout: expo
                    visible: wanted
                    shouldLayout: wanted
                    partialActivationFactor: 1
                    naturalX: window.x - targetScreen.geometry.x
                    naturalY: window.y - targetScreen.geometry.y
                    naturalWidth: window.width
                    naturalHeight: window.height
                    persistentKey: window.internalId
                    contentItem: KWinComponents.WindowThumbnail {
                        parent: cell
                        wId: cell.window.internalId
                    }
                }
            }
        }
    }

    NewWorkspaceHint {
        shown: effect.configuration.DynamicWorkspaces && tile.empty && tile.desktopCount > 1
            && KWinComponents.Workspace.desktops[KWinComponents.Workspace.desktops.length - 1].id === tile.desktop.id
        iconSize: Math.min(tile.width, tile.height) * 0.4
        showText: false
    }

    HoverHandler {
        id: hover
    }

    // Workspace number or name, bottom-left.
    Rectangle {
        visible: tile.labelMode !== Constants.WorkspaceThumbnailLabels.None && labelText.text !== ""
        anchors { left: parent.left; bottom: parent.bottom; margins: Kirigami.Units.smallSpacing }
        width: labelText.implicitWidth + Kirigami.Units.largeSpacing
        height: labelText.implicitHeight + Kirigami.Units.smallSpacing
        radius: Math.min(tile.radius, height / 2)
        color: Qt.rgba(0, 0, 0, 0.6)

        Text {
            id: labelText
            anchors.centerIn: parent
            color: "white"
            font.pixelSize: Math.max(10, Math.min(Kirigami.Units.gridUnit, tile.height / 6))
            elide: Text.ElideRight
            text: tile.labelMode === Constants.WorkspaceThumbnailLabels.Number
                ? String(tile.desktop.x11DesktopNumber)
                : tile.desktop.name
        }
    }

    // Removes an empty workspace; never offered for the last remaining one.
    Rectangle {
        id: closeBox
        readonly property bool offered: tile.closeButton && tile.empty && tile.desktopCount > 1
        visible: offered && (hover.hovered || closeHover.hovered)
        anchors { right: parent.right; top: parent.top; margins: Kirigami.Units.smallSpacing }
        width: Kirigami.Units.gridUnit * 1.4
        height: width
        radius: width / 2
        color: closeHover.hovered ? Kirigami.Theme.negativeTextColor : Qt.rgba(0, 0, 0, 0.6)

        Text {
            anchors.centerIn: parent
            text: "\u2715"
            color: "white"
            font.pixelSize: parent.height * 0.5
        }

        HoverHandler {
            id: closeHover
        }

        TapHandler {
            onPressedChanged: if (pressed) { effect.claimTap(); }
            onTapped: KWinComponents.Workspace.removeDesktop(tile.desktop)
        }
    }

    TapHandler {
        onPressedChanged: if (pressed) { effect.claimTap(); }
        onTapped: {
            if (closeBox.visible && closeHover.hovered) {
                return;
            }
            if (tile.current) {
                effect.deactivate();
            } else {
                KWinComponents.Workspace.currentDesktop = tile.desktop;
            }
        }
    }

    // Dropping a window thumbnail from the grid moves that window here.
    DropArea {
        anchors.fill: parent
        keys: ["kwin-window"]
        onDropped: drop => {
            drop.source.desktops = [tile.desktop];
            drop.accept();
        }
    }
}
