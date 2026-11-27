/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

// GridMode=Scroll: one continuous vertical grid, centred in the body width.
Item {
    id: root

    property var host

    function navigate(key) {
        const page = Math.max(1, Math.floor(height / view.cellHeight)) * host.columns;
        switch (key) {
        case Qt.Key_PageUp: host.move(-page); return true;
        case Qt.Key_PageDown: host.move(page); return true;
        }
        return false;
    }

    GridView {
        id: view
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: cellWidth * host.columns
        cellWidth: root.host.cellW
        cellHeight: root.host.cellH
        clip: true
        model: root.host.entries
        currentIndex: root.host.current
        keyNavigationEnabled: false
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

        delegate: AppCell {
            required property var modelData
            required property int index
            width: view.cellWidth
            height: view.cellHeight
            entry: modelData
            host: root.host
            iconSize: root.host.iconPx
            selected: view.currentIndex === index
            onHovered: root.host.current = index
            onLaunched: root.host.launch(index)
        }
    }
}
