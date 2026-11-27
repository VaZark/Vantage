/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// A folder drawn as an app icon: a rounded tile with a preview of the contained apps,
// 3x3 like GNOME, up to nine icons.
Item {
    id: tile

    property var icons: []
    property bool highlighted: false
    readonly property int side: 3
    readonly property real pad: width * 0.12
    readonly property real gap: width * 0.05

    width: Kirigami.Units.iconSizes.huge
    height: width

    Rectangle {
        anchors.fill: parent
        radius: tile.width * 0.24
        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.16)
        border.width: tile.highlighted ? 2 : 0
        border.color: Kirigami.Theme.highlightColor
    }

    Grid {
        anchors.fill: parent
        anchors.margins: tile.pad
        columns: tile.side
        spacing: tile.gap
        Repeater {
            model: tile.icons.slice(0, tile.side * tile.side)
            delegate: Kirigami.Icon {
                required property var modelData
                width: (tile.width - 2 * tile.pad - (tile.side - 1) * tile.gap) / tile.side
                height: width
                source: modelData
            }
        }
    }
}
