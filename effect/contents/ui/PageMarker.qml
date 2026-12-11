/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// GNOME's page navigation hint: a soft edge strip with a chevron, shown on the side where a
// next / previous page exists. Click it, or rest a dragged icon on it, to go there. `direction` is -1 (previous) or +1 (next).
Item {
    id: marker

    property int direction: 1
    property bool vertical: false
    property bool available: false
    // Follows the grid scale (physical screen size / resolution), so the chevron grows with the icons.
    property real unit: 1
    property bool dragTurns: false
    signal activated()
    // An icon released on the marker stays where it was.
    signal droppedHere()

    readonly property bool hovered: hover.hovered
    opacity: available ? (hovered ? 1 : 0.85) : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }

    Rectangle {
        anchors.fill: parent
        // Fades out toward the content, like the hint on GNOME's app grid.
        gradient: Gradient {
            orientation: marker.vertical ? Gradient.Vertical : Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, marker.direction < 0 ? (marker.hovered ? 0.28 : 0.14) : 0) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, marker.direction < 0 ? 0 : (marker.hovered ? 0.28 : 0.14)) }
        }
    }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: Math.min(Kirigami.Units.iconSizes.large * marker.unit, marker.width, marker.height)
        height: width
        isMask: true
        color: Kirigami.Theme.textColor
        source: marker.vertical ? (marker.direction < 0 ? "go-up-symbolic" : "go-down-symbolic")
                                : (marker.direction < 0 ? "go-previous-symbolic" : "go-next-symbolic")
    }

    DropArea {
        id: drop
        anchors.fill: parent
        keys: ["vantage-app"]
        enabled: marker.dragTurns
        onDropped: event => {
            event.accept();
            marker.droppedHere();
        }
    }
    // Repeats while the drag stays, one page per delay.
    Timer {
        interval: effect.configuration.GridDragPageDelay
        running: drop.containsDrag
        repeat: true
        onTriggered: marker.activated()
    }

    HoverHandler { id: hover }
    TapHandler {
        enabled: marker.available
        onPressedChanged: if (pressed) { effect.claimTap(); }
        onTapped: marker.activated()
    }
}
