/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// One result in the search view: large icon, title and a one-line description.
// `plain` rows (calculator, unit conversion) are just text. The selected row is
// a rounded pill, as in GNOME Shell.
Item {
    id: row

    property var result: ({})
    property bool selected: false
    property bool plain: false
    readonly property real iconSize: Kirigami.Units.iconSizes.large

    signal hovered
    signal clicked

    implicitHeight: plain ? Kirigami.Units.gridUnit * 2.5 : Kirigami.Units.gridUnit * 3.2
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.gridUnit * 0.8
        color: Kirigami.Theme.textColor
        opacity: row.selected ? 0.16 : (mouse.containsMouse ? 0.07 : 0)
        Behavior on opacity { NumberAnimation { duration: 100 } }
    }

    Kirigami.Icon {
        id: icon
        visible: !row.plain
        source: row.result.icon || ""
        width: row.iconSize
        height: row.iconSize
        anchors.left: parent.left
        anchors.leftMargin: Kirigami.Units.largeSpacing
        anchors.verticalCenter: parent.verticalCenter
    }

    Column {
        anchors.left: row.plain ? parent.left : icon.right
        anchors.leftMargin: Kirigami.Units.largeSpacing * (row.plain ? 2 : 1.5)
        anchors.right: parent.right
        anchors.rightMargin: Kirigami.Units.largeSpacing
        anchors.verticalCenter: parent.verticalCenter

        Kirigami.Heading {
            width: parent.width
            level: row.plain ? 2 : 4
            text: row.result.title || ""
            color: Kirigami.Theme.textColor
            elide: Text.ElideRight
            maximumLineCount: 1
        }
        Text {
            visible: !row.plain && text.length > 0
            width: parent.width
            text: row.result.subtitle || ""
            color: Kirigami.Theme.textColor
            opacity: 0.65
            font: Kirigami.Theme.smallFont
            elide: Text.ElideMiddle
            maximumLineCount: 1
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: row.hovered()
        onClicked: row.clicked()
    }
}
