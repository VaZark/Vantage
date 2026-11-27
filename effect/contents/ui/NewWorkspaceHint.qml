/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// The "+" shown on the empty workspace that dynamic workspaces keep at the end, like GNOME's
// trailing empty workspace: using it (switching to it, dropping a window on it) makes the
// script add the next empty one.
Item {
    id: hint

    property bool shown: false
    // Smaller for strip tiles than for the big boxes.
    property real iconSize: Kirigami.Units.iconSizes.huge
    property bool showText: true

    anchors.fill: parent
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.cornerRadius * 2
        color: Qt.rgba(0, 0, 0, 0.25)
    }
    Column {
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing
        Kirigami.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: hint.iconSize
            height: width
            source: "list-add-symbolic"
            isMask: true
            color: "white"
            opacity: 0.85
        }
        Text {
            visible: hint.showText
            anchors.horizontalCenter: parent.horizontalCenter
            text: i18nd("kwin", "New Workspace")
            color: "white"
            opacity: 0.85
            font: Kirigami.Theme.defaultFont
        }
    }
}
