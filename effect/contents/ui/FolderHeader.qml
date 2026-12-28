/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Heading of an open folder, above its icons: Back and the folder's name (click or F2 to rename).
// An icon dragged out of the folder is dropped here to remove it, or held here to go back with it
// still in hand (GridDragFolderDelay).
Item {
    id: header

    property var folderLayer
    readonly property var folder: folderLayer.folder
    readonly property bool editing: title.activeFocus

    // Editing is over: the grid takes the keyboard back.
    signal done()

    implicitHeight: title.implicitHeight + Kirigami.Units.largeSpacing

    function edit() {
        title.forceActiveFocus();
        title.selectAll();
    }

    function commit() {
        const name = title.text.trim();
        if (folder && name.length > 0 && name !== folder.name) {
            folderLayer.store.rename(folderLayer.openId, name);
        }
        revert();
    }

    function revert() {
        title.text = Qt.binding(() => header.folder ? header.folder.name : "");
    }

    // The grid's "tap on empty space" handler sees this press too.
    TapHandler {
        onPressedChanged: if (pressed) { effect.claimTap(); }
    }

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.cornerRadius
        visible: header.folderLayer.dragging
        color: Kirigami.Theme.highlightColor
        opacity: drop.containsDrag ? 0.35 : 0.12
    }

    DropArea {
        id: drop
        anchors.fill: parent
        keys: ["vantage-app"]
        enabled: header.folderLayer.dragging && header.folderLayer.isOpen
        onDropped: event => {
            event.accept();
            header.folderLayer.removeDragged();
        }
    }

    Timer {
        interval: effect.configuration.GridDragFolderDelay
        running: interval > 0 && drop.containsDrag && header.folderLayer.isOpen && header.folderLayer.settled
        onTriggered: header.folderLayer.closeUnderDrag()
    }

    QQC2.ToolButton {
        id: back
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        focusPolicy: Qt.NoFocus
        icon.name: "go-previous-symbolic"
        text: !header.folderLayer.dragging ? "Back"
            : effect.configuration.GridDragFolderDelay > 0 ? "Hold to go back, drop to remove" : "Drop to remove from folder"
        onPressedChanged: if (pressed) { effect.claimTap(); }
        onClicked: {
            header.commit();
            header.folderLayer.close();
            header.done();
        }
    }

    QQC2.TextField {
        id: title
        anchors.centerIn: parent
        width: Math.max(0, Math.min(Kirigami.Units.gridUnit * 16, parent.width - 2 * (back.width + Kirigami.Units.largeSpacing)))
        horizontalAlignment: TextInput.AlignHCenter
        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.8
        selectByMouse: true
        activeFocusOnPress: true
        onPressed: effect.claimTap()
        text: header.folder ? header.folder.name : ""
        // GNOME: no field chrome until you hover or edit; a pencil hints that it is editable.
        background: Rectangle {
            radius: Kirigami.Units.cornerRadius
            color: title.activeFocus ? Qt.rgba(1, 1, 1, 0.08) : (titleHover.hovered ? Qt.rgba(1, 1, 1, 0.05) : "transparent")
            border.width: title.activeFocus ? 2 : 0
            border.color: Kirigami.Theme.highlightColor
        }
        HoverHandler { id: titleHover }
        Kirigami.Icon {
            anchors.right: parent.right
            anchors.rightMargin: Kirigami.Units.largeSpacing
            anchors.verticalCenter: parent.verticalCenter
            width: Kirigami.Units.iconSizes.small
            height: width
            source: "document-edit-symbolic"
            visible: !title.activeFocus && titleHover.hovered
            opacity: 0.7
        }
        onEditingFinished: header.commit()
        // Keys end the edit by handing the keyboard back, which finishes it.
        Keys.onReturnPressed: header.done()
        Keys.onEnterPressed: header.done()
        Keys.onDownPressed: header.done()
        Keys.onEscapePressed: event => {
            header.revert();
            header.done();
            event.accepted = true;
        }
    }
}
