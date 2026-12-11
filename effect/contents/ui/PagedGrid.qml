/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// GridMode=Pages: snapping pages with dots, side by side (horizontal orientation) or
// stacked (vertical orientation, dots in the side margin). Swipe or drag, mouse wheel and
// touchpad, dot click, PageUp/PageDown, Home/End and arrow keys move between pages.
Item {
    id: root

    property var host
    readonly property bool vertical: host.vertical
    readonly property int perPage: host.columns * Math.max(1, host.rows)
    readonly property int pageCount: Math.max(1, Math.ceil(host.entries.length / perPage))
    readonly property int currentPage: Math.min(pageCount - 1, Math.floor(host.current / perPage))

    function goToPage(page) {
        const p = Math.max(0, Math.min(pageCount - 1, page));
        host.current = Math.min(host.entries.length - 1, p * perPage);
    }

    // Horizontal: left/right run on across pages, up/down stay in the page's column.
    // Vertical: up/down run on across pages (the default arrows), so only page keys here.
    function navigate(key) {
        const i = host.current;
        const first = currentPage * perPage;
        const last = Math.min(host.entries.length, first + perPage);
        switch (key) {
        case Qt.Key_PageUp: goToPage(currentPage - 1); return true;
        case Qt.Key_PageDown: goToPage(currentPage + 1); return true;
        }
        if (vertical) {
            return false;
        }
        switch (key) {
        case Qt.Key_Up: if (i - host.columns >= first) { host.current = i - host.columns; } return true;
        case Qt.Key_Down: if (i + host.columns < last) { host.current = i + host.columns; } return true;
        }
        return false;
    }

    onCurrentPageChanged: list.currentIndex = currentPage

    ListView {
        id: list
        anchors.left: parent.left
        anchors.top: parent.top
        width: parent.width
        height: root.vertical ? parent.height : parent.height - root.host.dotsHeight
        orientation: root.vertical ? ListView.Vertical : ListView.Horizontal
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: Kirigami.Units.longDuration
        boundsBehavior: Flickable.StopAtBounds
        // While dragging every page stays alive: turning far enough would otherwise destroy
        // the cell that owns the drag.
        cacheBuffer: root.dragging ? (root.vertical ? height : width) * root.pageCount : width * 2
        clip: true
        model: root.pageCount
        onMovementEnded: if (currentIndex !== root.currentPage) { root.goToPage(currentIndex); }

        // GridSwipeThreshold / GridFlickVelocity: a drag of that share of the page, or a flick
        // faster than that, turns the page (the default snap needs half a page).
        property real dragFrom: 0
        readonly property real pos: root.vertical ? contentY : contentX
        onDragStarted: dragFrom = pos
        onDragEnded: {
            const delta = pos - dragFrom;
            const size = root.vertical ? height : width;
            const speed = Math.abs(root.vertical ? verticalVelocity : horizontalVelocity);
            const flick = effect.configuration.GridFlickVelocity;
            const far = Math.abs(delta) >= size * effect.configuration.GridSwipeThreshold / 100;
            if (delta !== 0 && (far || (flick > 0 && speed >= flick))) {
                root.goToPage(root.currentPage + (delta > 0 ? 1 : -1));
            }
        }

        delegate: Item {
            id: page
            required property int index
            width: list.width
            height: list.height

            Grid {
                // First line, not the middle of the page; a short row is centred or starts at the
                // grid's start edge (GridSearchAlign).
                x: (page.width - root.host.shownColumns * root.host.cellW) / 2
                y: 0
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
                        inFolder: root.host.inFolder === true
                        iconSize: root.host.iconPx
                        selected: root.host.current === global
                        onHovered: if (!list.moving && !list.dragging) { root.host.current = global; }
                        onLaunched: root.host.launch(global)
                        onMenuRequested: scenePos => root.host.showAppMenu(entry, scenePos)
                    }
                }
            }
        }
    }

    // One page per notch, debounced so a free-spinning wheel cannot skip pages. A touchpad
    // accumulates pixels until a page's worth of scrolling. ScrollSpeed shortens the
    // debounce and the threshold; ScrollNatural flips the direction.
    // Above the list: a vertical ListView would swallow the wheel itself.
    Item {
        anchors.fill: list
        WheelHandler {
            property real acc: 0
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                const touchpad = event.pixelDelta.x !== 0 || event.pixelDelta.y !== 0;
                const src = touchpad ? event.pixelDelta : event.angleDelta;
                const d = src.y !== 0 ? src.y : src.x;
                if (d === 0 || wheelLimit.running) {
                    return;
                }
                const speed = effect.configuration.ScrollSpeed / 100;
                acc += d;
                if (Math.abs(acc) < (touchpad ? 80 / speed : 1)) {
                    return;
                }
                const sign = (acc > 0 ? -1 : 1) * (effect.configuration.ScrollNatural ? -1 : 1);
                acc = 0;
                root.goToPage(root.currentPage + sign);
                wheelLimit.interval = 250 / speed;
                wheelLimit.start();
            }
        }
    }
    Timer {
        id: wheelLimit
    }

    // GNOME-style hints where a previous / next page exists (GridPageMarkers). Horizontal pages put
    // them in the side margins; vertical pages along the top and bottom edge of the body. In a folder
    // they sit in the panel's padding. A drag resting on one turns the page (GridDragPageDelay).
    readonly property bool inFolderView: host.inFolder === true
    readonly property real markerSize: inFolderView ? host.sideMargin
        : vertical ? Kirigami.Units.gridUnit * 2 * host.screenScale
        : Math.max(Kirigami.Units.gridUnit * 2 * host.screenScale, host.sideMargin)
    // Is an icon of this view being dragged (the main grid's drag, or one inside the open folder)?
    readonly property bool dragging: {
        const layer = host.folderLayer;
        return !!layer && layer.dragging && (inFolderView ? layer.dragFromFolder : !layer.isOpen);
    }
    readonly property bool dragTurns: dragging && effect.configuration.GridDragPageDelay > 0
    readonly property bool markersOn: effect.configuration.GridPageMarkers || dragTurns
    PageMarker {
        direction: -1
        vertical: root.vertical
        unit: root.host.screenScale
        available: root.markersOn && root.currentPage > 0
        dragTurns: root.dragTurns
        x: root.vertical ? 0 : -root.markerSize
        y: root.vertical && root.inFolderView ? -root.markerSize : 0
        width: root.vertical ? root.width : root.markerSize
        height: root.vertical ? root.markerSize : list.height
        onActivated: root.goToPage(root.currentPage - 1)
        onDroppedHere: root.host.folderLayer.dropHandled = true
    }
    PageMarker {
        direction: 1
        vertical: root.vertical
        unit: root.host.screenScale
        available: root.markersOn && root.currentPage < root.pageCount - 1
        dragTurns: root.dragTurns
        x: root.vertical ? 0 : root.width
        y: !root.vertical ? 0 : root.inFolderView ? list.height : list.height - root.markerSize
        width: root.vertical ? root.width : root.markerSize
        height: root.vertical ? root.markerSize : list.height
        onActivated: root.goToPage(root.currentPage + 1)
        onDroppedHere: root.host.folderLayer.dropHandled = true
    }

    // Page dots: below the pages (horizontal) or in the right margin (vertical).
    Grid {
        x: root.vertical ? parent.width + Kirigami.Units.smallSpacing : (parent.width - width) / 2
        y: root.vertical ? (parent.height - height) / 2 : parent.height - height - Kirigami.Units.smallSpacing
        flow: root.vertical ? Grid.TopToBottom : Grid.LeftToRight
        rows: root.vertical ? root.pageCount : 1
        columns: root.vertical ? 1 : root.pageCount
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
                    onPressedChanged: if (pressed) { effect.claimTap(); }
                    onTapped: root.goToPage(index)
                }
            }
        }
    }
}
