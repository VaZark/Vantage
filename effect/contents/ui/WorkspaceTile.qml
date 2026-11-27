/*
    SPDX-License-Identifier: GPL-2.0-or-later

    The wallpaper texture and mini window thumbnails follow KWin's Overview effect
    (src/plugins/overview/Main.qml and DesktopView.qml,
    SPDX-FileCopyrightText: 2021 Vlad Zahorodnii, 2023 Niccolo Venerandi, GPL-2.0-or-later).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// One workspace thumbnail: backdrop plus a few scaled window thumbnails.
Item {
    id: tile

    required property KWinComponents.VirtualDesktop desktop
    required property KWinComponents.WindowModel windowModel
    property int backgroundMode: Constants.WorkspaceBackground.Wallpaper
    property int miniWindows: 4

    readonly property bool current: KWinComponents.Workspace.currentDesktop === desktop
    readonly property real screenScale: width / targetScreen.geometry.width

    Loader {
        id: wallpaper
        active: tile.backgroundMode === Constants.WorkspaceBackground.Wallpaper
        sourceComponent: KWinComponents.DesktopBackground {
            activity: KWinComponents.Workspace.currentActivity
            desktop: tile.desktop
            outputName: targetScreen.name
            width: tile.width
            height: tile.height
            visible: false
        }
    }

    Kirigami.ShadowedTexture {
        anchors.fill: parent
        source: wallpaper.item
        color: tile.backgroundMode === Constants.WorkspaceBackground.Flat
            ? Qt.lighter(Kirigami.Theme.backgroundColor, 1.4) : "transparent"
        radius: Kirigami.Units.cornerRadius
        shadow {
            size: Kirigami.Units.gridUnit
            color: Qt.rgba(0, 0, 0, 0.3)
            yOffset: 2
        }
        border.width: tile.current || hover.hovered ? Kirigami.Units.smallSpacing : 0
        border.color: hover.hovered ? Kirigami.Theme.focusColor : Kirigami.Theme.highlightColor
    }

    // Window thumbnails are laid out at real size and scaled down as a block.
    Item {
        visible: tile.miniWindows > 0
        width: targetScreen.geometry.width
        height: targetScreen.geometry.height
        scale: tile.screenScale
        transformOrigin: Item.TopLeft

        Repeater {
            model: KWinComponents.WindowFilterModel {
                activity: KWinComponents.Workspace.currentActivity
                desktop: tile.desktop
                screenName: targetScreen.name
                windowModel: tile.windowModel
                windowType: ~KWinComponents.WindowFilterModel.Dock &
                            ~KWinComponents.WindowFilterModel.Desktop &
                            ~KWinComponents.WindowFilterModel.Notification &
                            ~KWinComponents.WindowFilterModel.CriticalNotification
            }

            KWinComponents.WindowThumbnail {
                required property int index
                required property KWinComponents.Window window

                visible: index < tile.miniWindows && !window.minimized
                wId: window.internalId
                x: window.x - targetScreen.geometry.x
                y: window.y - targetScreen.geometry.y
                width: window.width
                height: window.height
                z: window.stackingOrder
            }
        }
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: {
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
