/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kwin as KWinComponents

// Placeholder per-output view. Layouts replace the body in later commits.
Item {
    id: root
    focus: true

    readonly property QtObject targetScreen: KWinComponents.SceneView.screen

    Rectangle {
        anchors.fill: parent
        color: "#1d1d20"
        opacity: effect.activated ? 0.92 : 0
        Behavior on opacity {
            NumberAnimation { duration: effect.animationDuration; easing.type: Easing.OutCubic }
        }
    }

    Text {
        anchors.centerIn: parent
        color: "white"
        font.pixelSize: 28
        text: "Gnomify overview (layout: " + effect.configuration.Layout + ")"
    }

    MouseArea {
        anchors.fill: parent
        onClicked: effect.deactivate()
    }

    Keys.onEscapePressed: effect.deactivate()
}
