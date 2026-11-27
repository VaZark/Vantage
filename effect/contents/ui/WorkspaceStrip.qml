/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// A row (or column) of workspace thumbnails. Fixed thickness; tiles shrink
// when there are too many to fit along the strip.
Item {
    id: strip

    required property KWinComponents.WindowModel windowModel
    property bool vertical: false
    // Thickness of the strip across its short axis, before padding.
    property real tileThickness: vertical ? Kirigami.Units.gridUnit * 12 : Kirigami.Units.gridUnit * 8
    readonly property real thickness: tileThickness + Kirigami.Units.largeSpacing * 2

    readonly property real aspect: targetScreen.geometry.width / targetScreen.geometry.height
    readonly property int count: Math.max(tiles.count, 1)
    readonly property real spacing: Kirigami.Units.largeSpacing
    readonly property real longAxis: vertical ? height : width
    readonly property real fit: Math.min(1, (longAxis - spacing * (count + 1)) /
        (count * (vertical ? tileThickness / aspect : tileThickness * aspect)))
    readonly property real tileWidth: (vertical ? tileThickness : tileThickness * aspect) * fit
    readonly property real tileHeight: (vertical ? tileThickness / aspect : tileThickness) * fit

    KWinComponents.VirtualDesktopModel {
        id: desktopModel
    }

    Grid {
        anchors.centerIn: parent
        flow: strip.vertical ? Grid.TopToBottom : Grid.LeftToRight
        rows: strip.vertical ? strip.count : 1
        columns: strip.vertical ? 1 : strip.count
        spacing: strip.spacing

        Repeater {
            id: tiles
            model: desktopModel

            WorkspaceTile {
                width: strip.tileWidth
                height: strip.tileHeight
                windowModel: strip.windowModel
                backgroundMode: effect.configuration.WorkspaceBackground
                miniWindows: effect.configuration.MiniWindows
            }
        }
    }
}
