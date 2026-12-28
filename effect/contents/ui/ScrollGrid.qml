/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// GridMode=Scroll: one continuous grid. Vertical orientation lists rows top to bottom
// (endless, scrolls down); horizontal orientation flows by columns, `rows` high, and
// scrolls sideways. Wheel, touchpad, drag, keyboard (selection stays visible) and a slim
// overlay scrollbar.
Item {
    id: root

    property var host
    readonly property bool vertical: host.vertical
    // Cells per column strip in horizontal orientation.
    readonly property int rows: Math.max(1, host.rows)

    // Position of a cell along the scroll axis, and its extent.
    function cellStart(i) {
        return vertical ? Math.floor(i / host.columns) * host.cellH : Math.floor(i / rows) * host.cellW;
    }

    // Smoothly scroll the minimum distance that shows the selected cell completely.
    function reveal() {
        const start = cellStart(host.current);
        const extent = vertical ? host.cellH : host.cellW;
        const pos = vertical ? view.contentY : view.contentX;
        const size = vertical ? view.height : view.width;
        const cur = scroller.running ? scroller.target : pos;
        if (start < cur) {
            scroller.animateTo(start);
        } else if (start + extent > cur + size) {
            scroller.animateTo(start + extent - size);
        }
    }

    // A new list (a folder opened or closed, a rename) resets the view: show the selection again.
    function resync() {
        scroller.stop();
        view.currentIndex = Qt.binding(() => root.host.current);
        view.forceLayout();
        view.positionViewAtIndex(root.host.current, GridView.Contain);
    }
    Connections {
        target: root.host
        function onEntriesChanged() { Qt.callLater(root.resync); }
    }

    function navigate(key) {
        const n = host.entries.length;
        const i = host.current;
        const last = n - 1;
        if (vertical) {
            const step = Math.max(1, Math.floor(height / host.cellH)) * host.columns;
            switch (key) {
            case Qt.Key_PageUp: host.current = Math.max(0, i - step); return true;
            case Qt.Key_PageDown: host.current = Math.min(last, i + step); return true;
            }
            return false;
        }
        // Column flow: Up/Down stay in the strip, Left/Right jump a whole column.
        const strip = Math.max(1, Math.floor(width / host.cellW)) * rows;
        switch (key) {
        case Qt.Key_Up: if (i % rows !== 0) { host.current = i - 1; } return true;
        case Qt.Key_Down: if (i % rows !== rows - 1 && i < last) { host.current = i + 1; } return true;
        case Qt.Key_Left: if (i - rows >= 0) { host.current = i - rows; } return true;
        case Qt.Key_Right:
            if (i + rows <= last) {
                host.current = i + rows;
            } else if (Math.floor(i / rows) < Math.floor(last / rows)) {
                host.current = last;
            }
            return true;
        case Qt.Key_PageUp: host.current = Math.max(0, i - strip); return true;
        case Qt.Key_PageDown: host.current = Math.min(last, i + strip); return true;
        }
        return false;
    }

    GridView {
        id: view
        property bool fromHover: false

        // Vertical: fixed width, full height. Horizontal: whole rows only, centred.
        x: root.vertical ? (root.width - width) / 2 : 0
        y: root.vertical ? 0 : (root.height - height) / 2
        width: root.vertical ? cellWidth * root.host.shownColumns : root.width
        height: root.vertical ? root.height : Math.min(root.height, cellHeight * root.rows)
        cellWidth: root.host.cellW
        cellHeight: root.host.cellH
        flow: root.vertical ? GridView.FlowLeftToRight : GridView.FlowTopToBottom
        clip: true
        model: root.host.entries
        currentIndex: root.host.current
        keyNavigationEnabled: false
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        onCurrentIndexChanged: if (!fromHover) { root.reveal(); }
        onMovementStarted: scroller.stop()

        delegate: AppCell {
            required property var modelData
            required property int index
            width: view.cellWidth
            height: view.cellHeight
            entry: modelData
            host: root.host
            iconSize: root.host.iconPx
            selected: view.currentIndex === index
            onHovered: {
                // Hovering must not scroll the view under the pointer.
                view.fromHover = true;
                root.host.current = index;
                view.fromHover = false;
            }
            onLaunched: root.host.launch(index)
            onMenuRequested: scenePos => root.host.showAppMenu(entry, scenePos)
        }
    }

    WheelScroller {
        id: scroller
        flickable: view
        horizontal: !root.vertical
        notchPx: root.host.cellH
    }

    OverlayScrollBar {
        flickable: view
        horizontal: !root.vertical
        // Vertical: in the side margin; horizontal: along the bottom of the body.
        x: root.vertical ? view.x + view.width + Kirigami.Units.smallSpacing : view.x
        y: root.vertical ? view.y : root.height - height
        width: root.vertical ? Kirigami.Units.smallSpacing * 1.5 : view.width
        height: root.vertical ? view.height : Kirigami.Units.smallSpacing * 1.5
    }
}
