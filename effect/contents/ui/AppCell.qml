/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

// One application (or folder) tile: icon and a one-line label inside a padded square. The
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
    // Padding inside the tile and the gap between icon and name: GridTilePadding / GridLabelGap,
    // handed down by the grid (or the folder popup, scaled to fit).
    readonly property real padding: host ? host.tilePadding : effect.configuration.GridTilePadding
    readonly property real labelGap: host ? host.labelGap : effect.configuration.GridLabelGap
    // A name wider than its slot is elided; the selected tile then grows downward to show it whole.
    readonly property bool expanded: selected && nameMetrics.advanceWidth > content.width
    z: expanded ? 10 : 0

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
        id: block
        anchors.top: tile.top
        anchors.horizontalCenter: tile.horizontalCenter
        anchors.topMargin: cell.gutter / 2
        // Every tile is the same square, so edges line up whatever the names are; only the selected
        // tile with a long name grows (downward, over the row below).
        height: tile.height - cell.gutter + (cell.expanded ? nameText.implicitHeight - nameMetrics.height : 0)
        width: tile.width - cell.gutter
        Behavior on height { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        // GNOME's overview tile radius is 24 px next to a 96 px icon.
        radius: Kirigami.Units.gridUnit * 1.3
        // GNOME style: a faint neutral wash on hover or selection, stronger for a drop target.
        // The accent colour is opt-in (GridHighlightAccent); the insertion marker keeps it.
        readonly property bool accent: effect.configuration.GridHighlightAccent
        color: accent ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
        // A folder is a raised block (GNOME's .app-folder) around its icons and its name, always visible.
        opacity: dropArea.containsDrag ? (accent ? 0.35 : 0.3) : cell.selected ? (accent ? 0.35 : cell.isFolder ? 0.22 : 0.1)
                                                                 : cell.isFolder ? 0.14 : 0
    }

    Column {
        id: content
        anchors.top: tile.top
        anchors.horizontalCenter: tile.horizontalCenter
        anchors.topMargin: cell.gutter / 2 + cell.padding
        width: tile.width - cell.gutter - 2 * cell.padding
        spacing: cell.labelGap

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
        }
        Text {
            id: nameText
            width: parent.width
            text: cell.entry.name
            color: Kirigami.Theme.textColor
            font.family: Kirigami.Theme.defaultFont.family
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * effect.configuration.GridLabelSize / 100
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: cell.expanded ? 3 : 1
            wrapMode: Text.Wrap
        }
        TextMetrics {
            id: nameMetrics
            font: nameText.font
            text: cell.entry.name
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
