/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// One application tile: icon and a two-line label inside a padded cell. The cell size
// is decided by AppGrid; the selection highlight fills the cell minus a small gutter.
Item {
    id: cell

    property var entry
    property bool selected: false
    property real iconSize: Kirigami.Units.iconSizes.huge
    readonly property real gutter: Kirigami.Units.smallSpacing
    readonly property real padding: Kirigami.Units.largeSpacing

    signal hovered()
    signal launched()

    Rectangle {
        anchors.fill: parent
        anchors.margins: cell.gutter / 2
        radius: Kirigami.Units.cornerRadius
        color: Kirigami.Theme.highlightColor
        opacity: cell.selected ? 0.35 : 0
    }

    Column {
        anchors.fill: parent
        anchors.margins: cell.gutter / 2 + cell.padding
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: cell.iconSize
            height: width
            source: cell.entry.icon
        }
        Text {
            width: parent.width
            text: cell.entry.name
            color: Kirigami.Theme.textColor
            font: Kirigami.Theme.defaultFont
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
        }
    }

    HoverHandler {
        onHoveredChanged: if (hovered) { cell.hovered(); }
    }
    TapHandler {
        onTapped: cell.launched()
    }
}
