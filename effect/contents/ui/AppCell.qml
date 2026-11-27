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
    readonly property bool dragEnabled: flayer !== null && flayer.foldersOn && !isFolder
    // Pointer handlers also see presses through the popup's backdrop, so cells under it sleep.
    readonly property bool covered: !inFolder && flayer !== null && flayer.isOpen
    readonly property real gutter: Kirigami.Units.smallSpacing
    readonly property real padding: Kirigami.Units.largeSpacing

    signal hovered()
    signal launched()

    Rectangle {
        anchors.fill: parent
        anchors.margins: cell.gutter / 2
        radius: Kirigami.Units.cornerRadius
        color: Kirigami.Theme.highlightColor
        opacity: cell.selected || dropArea.containsDrag ? 0.35 : 0
    }

    Column {
        anchors.fill: parent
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
            icons: cell.isFolder ? cell.entry.icons : []
            highlighted: dropArea.containsDrag
        }
        Text {
            width: parent.width
            text: cell.entry.name
            color: Kirigami.Theme.textColor
            font: Kirigami.Theme.defaultFont
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
        }
    }

    HoverHandler {
        enabled: !cell.covered
        onHoveredChanged: if (hovered) { cell.hovered(); }
    }
    TapHandler {
        enabled: !cell.covered
        onTapped: {
            if (cell.host) {
                cell.host.cellTapStamp = Date.now();
            }
            cell.launched();
        }
    }

    DragHandler {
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
        anchors.fill: parent
        keys: ["gnomify-app"]
        enabled: cell.flayer !== null && cell.flayer.dragging && !cell.inFolder && !cell.flayer.isOpen
                 && cell.flayer.dragKey !== cell.entry.key
        onDropped: drop => {
            drop.accept();
            cell.flayer.dropOn(cell.entry);
        }
    }
}
