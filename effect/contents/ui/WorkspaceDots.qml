/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

// GNOME Shell style workspace indicator: one small dot per workspace, the
// current one is a wide pill. Click a dot to switch, scroll to cycle. The pill
// morphs between dots because each dot animates its own length.
// A copy of this drawing lives in plasmoid/vantage-launcher (a
// plasmoid cannot import the effect's QML); keep the two alike.
Item {
    id: dots

    property bool vertical: false
    readonly property var desktops: KWinComponents.Workspace.desktops
    readonly property var current: KWinComponents.Workspace.currentDesktop

    readonly property real dotSize: Kirigami.Units.gridUnit * 0.5
    readonly property real pillLength: dotSize * 2.6
    readonly property real gap: dotSize * 0.7
    readonly property real along: Math.max(0, desktops.length - 1) * (dotSize + gap) + pillLength

    implicitWidth: vertical ? dotSize : along
    implicitHeight: vertical ? along : dotSize

    Grid {
        anchors.centerIn: parent
        flow: dots.vertical ? Grid.TopToBottom : Grid.LeftToRight
        // One column when vertical; a Grid with the default columns would lay
        // the dots out in a row of two.
        columns: dots.vertical ? 1 : Math.max(1, dots.desktops.length)
        spacing: dots.gap

        Repeater {
            model: dots.desktops

            Rectangle {
                id: dot
                required property var modelData
                readonly property bool isCurrent: modelData === dots.current
                readonly property real length: isCurrent ? dots.pillLength : dots.dotSize
                readonly property real grow: mouse.containsMouse && !isCurrent ? 1.25 : 1

                width: dots.vertical ? dots.dotSize : length
                height: dots.vertical ? length : dots.dotSize
                radius: Math.min(width, height) / 2
                // Only the hovered dot grows, and only visually: scale is not part of the layout, so the
                // other dots and the pill never move.
                scale: grow
                color: Kirigami.Theme.textColor
                opacity: isCurrent ? 0.95 : (mouse.containsMouse ? 0.7 : 0.4)

                Behavior on width { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    anchors.margins: -dots.gap / 2
                    hoverEnabled: true
                    onClicked: KWinComponents.Workspace.currentDesktop = dot.modelData
                }
            }
        }
    }
}
