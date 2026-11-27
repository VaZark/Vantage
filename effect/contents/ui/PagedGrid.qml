/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// GridMode=Pages: GNOME-style horizontal pages with dots. Swipe or drag, mouse wheel,
// dot click, PageUp/PageDown and arrow keys move between pages.
Item {
    id: root

    property var host
    readonly property int perPage: host.columns * Math.max(1, host.rows)
    readonly property int pageCount: Math.max(1, Math.ceil(host.entries.length / perPage))
    readonly property int currentPage: Math.min(pageCount - 1, Math.floor(host.current / perPage))

    function goToPage(page) {
        const p = Math.max(0, Math.min(pageCount - 1, page));
        host.current = Math.min(host.entries.length - 1, p * perPage);
    }

    // Left/right run on across pages; up/down stay in the page's column.
    function navigate(key) {
        const i = host.current;
        const first = currentPage * perPage;
        const last = Math.min(host.entries.length, first + perPage);
        switch (key) {
        case Qt.Key_PageUp: goToPage(currentPage - 1); return true;
        case Qt.Key_PageDown: goToPage(currentPage + 1); return true;
        case Qt.Key_Up: if (i - host.columns >= first) { host.current = i - host.columns; } return true;
        case Qt.Key_Down: if (i + host.columns < last) { host.current = i + host.columns; } return true;
        }
        return false;
    }

    onCurrentPageChanged: list.currentIndex = currentPage

    ListView {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: parent.height - root.host.dotsHeight
        orientation: ListView.Horizontal
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: Kirigami.Units.longDuration
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: width * 2
        clip: true
        model: root.pageCount
        onMovementEnded: if (currentIndex !== root.currentPage) { root.goToPage(currentIndex); }

        delegate: Item {
            id: page
            required property int index
            width: list.width
            height: list.height

            Grid {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                columns: root.host.columns
                Repeater {
                    model: Math.max(0, Math.min(root.perPage, root.host.entries.length - page.index * root.perPage))
                    delegate: AppCell {
                        required property int index
                        readonly property int global: page.index * root.perPage + index
                        width: root.host.cellW
                        height: root.host.cellH
                        entry: root.host.entries[global]
                        host: root.host
                        iconSize: root.host.iconPx
                        selected: root.host.current === global
                        onHovered: if (!list.moving && !list.dragging) { root.host.current = global; }
                        onLaunched: root.host.launch(global)
                    }
                }
            }
        }
    }

    // One page per notch, debounced so a free-spinning wheel cannot skip pages.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse
        onWheel: event => {
            if (wheelLimit.running) {
                return;
            }
            const d = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            if (d !== 0) {
                root.goToPage(root.currentPage + (d > 0 ? -1 : 1));
                wheelLimit.start();
            }
        }
    }
    Timer {
        id: wheelLimit
        interval: 250
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.largeSpacing
        visible: root.pageCount > 1

        Repeater {
            model: root.pageCount
            delegate: Rectangle {
                required property int index
                width: Kirigami.Units.smallSpacing * 2.5
                height: width
                radius: width / 2
                color: Kirigami.Theme.textColor
                opacity: index === root.currentPage ? 0.9 : 0.35
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }

                // Larger hit area than the dot itself.
                TapHandler {
                    margin: Kirigami.Units.largeSpacing
                    onTapped: root.goToPage(index)
                }
            }
        }
    }
}
