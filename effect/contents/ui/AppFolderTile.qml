/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// The preview of a folder: a fixed 3x3 grid of slots, filled from the top-left, so a folder with two
// apps shows them in the first two slots of the first row and the icons never move around the block.
// The grid itself is centred in the icon square by equal padding. GNOME shows four (2x2); nine is kept
// on purpose, see docs/parity.md. The raised block behind it, which also holds the name, belongs to
// AppCell.
Item {
    id: tile

    property var icons: []
    readonly property int side: 3
    readonly property real pad: width * 0.12
    readonly property real gap: width * 0.05
    readonly property real sub: (width - 2 * pad - (side - 1) * gap) / side
    readonly property var shown: icons.slice(0, side * side)

    width: Kirigami.Units.iconSizes.huge
    height: width

    Grid {
        anchors.fill: parent
        anchors.margins: tile.pad
        columns: tile.side
        spacing: tile.gap
        Repeater {
            model: tile.shown
            delegate: Kirigami.Icon {
                required property var modelData
                width: tile.sub
                height: width
                source: modelData
            }
        }
    }
}
