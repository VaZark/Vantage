/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// One application (or folder) tile: icon and a two-line label inside a padded cell. The
// cell size is decided by AppGrid; the selection highlight fills the cell minus a small
// gutter. With `host` set, app cells can be dragged and cells accept drops (FolderLayer).
Item {
    id: cell

    property var entry
    property bool selected: false
    property real iconSize: Kirigami.Units.iconSizes.huge
    // AppGrid, for folder drag and drop; null disables both.
    property var host: null
    // Cells inside an open folder drag out but never accept drops.
    property bool inFolder: false
    readonly property bool isFolder: entry.kind === "folder"
    readonly property var flayer: host ? host.folderLayer : null
    readonly property bool dragEnabled: flayer !== null && (!inFolder || !isFolder)
    // Pointer handlers also see presses through the popup's backdrop, so cells under it sleep.
    readonly property bool covered: !inFolder && flayer !== null && flayer.isOpen
    // The slot (width x height) is icon + gap; the tile itself is only as big as its
    // content and sits in the middle, so spacing between tiles is a real gap, not padding.
    readonly property real tileW: host ? Math.min(width, host.tightW) : width
    readonly property real tileH: host ? Math.min(height, host.tightH) : height
    readonly property real gutter: Kirigami.Units.smallSpacing
    readonly property real padding: Kirigami.Units.largeSpacing

    signal hovered()
    signal launched()
    signal menuRequested(point scenePos)

    Item {
        id: tile
        anchors.centerIn: parent
        width: cell.tileW
        height: cell.tileH
    }

    Rectangle {
        anchors.fill: tile
        anchors.margins: cell.gutter / 2
        radius: Kirigami.Units.cornerRadius * 2
        // GNOME style: a faint neutral wash on hover or selection, stronger for a drop target.
        // The accent colour is opt-in (GridHighlightAccent); the insertion marker keeps it.
        readonly property bool accent: effect.configuration.GridHighlightAccent
        color: accent ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        opacity: dropArea.containsDrag ? (accent ? 0.35 : 0.2) : cell.selected ? (accent ? 0.35 : 0.1) : 0
    }

    Column {
        anchors.fill: tile
        anchors.margins: cell.gutter / 2 + cell.padding
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: cell.iconSize
            height: width
            visible: !cell.isFolder
            opacity: cell.flayer && cell.flayer.dragKey === cell.entry.key ? 0.3 : 1
            source: cell.isFolder ? "" : cell.entry.icon
        }
        AppFolderTile {
            anchors.horizontalCenter: parent.horizontalCenter
            width: cell.iconSize
            visible: cell.isFolder
            opacity: cell.flayer && cell.flayer.dragKey === cell.entry.key ? 0.3 : 1
            icons: cell.isFolder ? cell.entry.icons : []
            highlighted: dropArea.containsDrag
        }
        Text {
            width: parent.width
            text: cell.entry.name
            color: Kirigami.Theme.textColor
            font.family: Kirigami.Theme.defaultFont.family
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * effect.configuration.GridLabelSize / 100
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
        }
    }

    HoverHandler {
        parent: tile
        enabled: !cell.covered
        onHoveredChanged: if (hovered) { cell.hovered(); }
    }
    TapHandler {
        parent: tile
        enabled: !cell.covered
        // Stamped on press, not release: the grid's own TapHandler must know this gesture
        // belongs to a cell whichever handler sees the release first.
        onPressedChanged: if (pressed) { effect.claimTap(); }
        onTapped: cell.launched()
    }

    TapHandler {
        parent: tile
        enabled: !cell.covered
        acceptedButtons: Qt.RightButton
        onTapped: (eventPoint) => cell.menuRequested(eventPoint.scenePosition)
    }

    DragHandler {
        parent: tile
        enabled: cell.dragEnabled && !cell.covered
        target: null
        onActiveChanged: {
            if (active) {
                cell.flayer.beginDrag(cell.entry, centroid.scenePosition, cell.inFolder);
            } else {
                cell.flayer.endDrag();
            }
        }
        onCentroidChanged: if (active) { cell.flayer.moveDrag(centroid.scenePosition); }
    }

    DropArea {
        id: dropArea
        parent: tile
        anchors.fill: parent
        keys: ["vantage-app"]
        enabled: cell.flayer !== null && cell.flayer.dragging && cell.flayer.dragKey !== cell.entry.key
                 && (cell.inFolder ? cell.flayer.dragFromFolder : !cell.flayer.isOpen)
        // Where in the cell the drag is: the outer quarters place the icon before or after this one
        // (custom order only), the middle makes or fills a folder.
        property string zone: "onto"
        function zoneAt(x) {
            const f = cell.flayer;
            if (f === null) {
                return "onto";
            }
            if (cell.inFolder) {
                return x < width / 2 ? "before" : "after";
            }
            if (!f.foldersOn || cell.flayer.dragEntry === null || cell.flayer.dragEntry.kind === "folder") {
                return x < width / 2 ? "before" : "after";
            }
            return x < width * 0.25 ? "before" : x > width * 0.75 ? "after" : "onto";
        }
        onPositionChanged: drag => { zone = zoneAt(drag.x); }
        onEntered: drag => { zone = zoneAt(drag.x); }
        onDropped: drop => {
            drop.accept();
            cell.flayer.dropOn(cell.entry, zoneAt(drop.x));
        }
    }
    // Insertion marker while a drag is over the edge of a cell.
    Rectangle {
        parent: tile
        visible: dropArea.containsDrag && dropArea.zone !== "onto"
        width: 3
        height: parent.height
        radius: 1
        color: Kirigami.Theme.highlightColor
        x: dropArea.zone === "before" ? -width : parent.width
    }
}
