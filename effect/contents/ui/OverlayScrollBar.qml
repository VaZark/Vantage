/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// Slim scrollbar that floats over a Flickable and fades out when idle. Click or drag the
// track to scroll. Size it with anchors; it is vertical unless `horizontal` is set.
Item {
    id: bar

    property Flickable flickable
    property bool horizontal: false
    readonly property real viewport: flickable ? (horizontal ? flickable.width : flickable.height) : 1
    readonly property real total: flickable ? (horizontal ? flickable.contentWidth : flickable.contentHeight) : 1
    readonly property real origin: flickable ? (horizontal ? flickable.originX : flickable.originY) : 0
    readonly property real pos: flickable ? (horizontal ? flickable.contentX : flickable.contentY) : 0
    readonly property real range: Math.max(1, total - viewport)
    readonly property real length: horizontal ? width : height
    readonly property real thumbLen: Math.min(length, Math.max(Kirigami.Units.gridUnit * 2,
                                              length * Math.min(1, viewport / Math.max(1, total))))
    readonly property real thumbPos: (length - thumbLen) * Math.max(0, Math.min(1, (pos - origin) / range))
    property bool recent: false

    visible: total > viewport + 1 && opacity > 0
    opacity: recent || area.containsMouse || area.pressed ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }

    onPosChanged: {
        recent = true;
        idle.restart();
    }
    Timer {
        id: idle
        interval: 900
        onTriggered: bar.recent = false
    }

    function scrollToFraction(f) {
        flickable[horizontal ? "contentX" : "contentY"] = origin + Math.max(0, Math.min(1, f)) * range;
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(width, height) / 2
        color: Kirigami.Theme.textColor
        opacity: 0.12
    }
    Rectangle {
        x: bar.horizontal ? bar.thumbPos : 0
        y: bar.horizontal ? 0 : bar.thumbPos
        width: bar.horizontal ? bar.thumbLen : parent.width
        height: bar.horizontal ? parent.height : bar.thumbLen
        radius: Math.min(width, height) / 2
        color: Kirigami.Theme.textColor
        opacity: area.pressed ? 0.8 : 0.5
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        function update(m) {
            const p = bar.horizontal ? m.x : m.y;
            bar.scrollToFraction((p - bar.thumbLen / 2) / Math.max(1, bar.length - bar.thumbLen));
        }
        onPressed: m => update(m)
        onPositionChanged: m => { if (pressed) { update(m); } }
    }
}
