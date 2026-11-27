/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Everything folder-related that floats above the grid: the open-folder popup with its
// dimmed backdrop, and the drag ghost used while an app icon is dragged. AppGrid owns one
// of these per output; cells talk to it through `host.folderLayer`.
Item {
    id: fl

    property var host
    readonly property var store: effect.folderStore
    readonly property bool foldersOn: store.active

    // Open folder.
    property string openId: ""
    property int current: 0
    readonly property var folder: store.folderById(openId)
    readonly property bool isOpen: folder !== null
    // A folder lists its apps A-Z until one has been dragged inside it; then it keeps that order.
    readonly property var items: {
        if (!folder) {
            return [];
        }
        const apps = folder.apps.map(a => host.appMap[store.bare(a).toLowerCase()]).filter(e => !!e);
        return folder.custom ? apps : apps.sort((a, b) => a.name.localeCompare(b.name));
    }

    // Drag state.
    property bool dragging: false
    property var dragEntry: null
    readonly property string dragKey: dragging && dragEntry ? dragEntry.key : ""
    property bool dragFromFolder: false
    property bool dropHandled: false

    anchors.fill: parent
    z: 10

    function openFolder(id) {
        openId = id;
        current = 0;
    }

    function close() {
        openId = "";
    }

    // While a folder is open it owns the keyboard: arrows, page keys, Enter and Esc act on the
    // folder, never on the grid underneath. Focus goes back to the search field when it closes.
    onIsOpenChanged: {
        if (isOpen) {
            keys.forceActiveFocus();
        } else {
            host.focusSearch();
        }
    }

    FocusScope {
        id: keys
        anchors.fill: parent
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Return:
            case Qt.Key_Enter:
                fl.activate();
                break;
            case Qt.Key_Escape:
                fl.close();
                break;
            case Qt.Key_F2:
                title.forceActiveFocus();
                title.selectAll();
                break;
            case Qt.Key_Left:
            case Qt.Key_Right:
            case Qt.Key_Up:
            case Qt.Key_Down:
            case Qt.Key_PageUp:
            case Qt.Key_PageDown:
            case Qt.Key_Home:
            case Qt.Key_End:
                fl.navigate(event.key);
                break;
            default:
                return;
            }
            event.accepted = true;
        }
    }

    // Arrow keys while the popup is open (routed here by AppGrid). Always consumes.
    function navigate(key) {
        const n = items.length;
        switch (key) {
        case Qt.Key_Left: current = Math.max(0, current - 1); break;
        case Qt.Key_Right: current = Math.min(n - 1, current + 1); break;
        case Qt.Key_Up: if (current - popup.cols >= 0) { current -= popup.cols; } break;
        case Qt.Key_Down: if (current + popup.cols < n) { current += popup.cols; } break;
        case Qt.Key_PageUp: current = Math.max(0, current - popup.visibleRows * popup.cols); break;
        case Qt.Key_PageDown: current = Math.min(n - 1, current + popup.visibleRows * popup.cols); break;
        case Qt.Key_Home: current = 0; break;
        case Qt.Key_End: current = Math.max(0, n - 1); break;
        }
        return true;
    }

    function activate() {
        if (current >= 0 && current < items.length) {
            host.launchApp(items[current]);
        }
    }

    function beginDrag(entry, scenePos, fromFolder) {
        dragEntry = entry;
        dragFromFolder = fromFolder;
        dragging = true;
        moveDrag(scenePos);
    }

    function moveDrag(scenePos) {
        const p = fl.mapFromItem(null, scenePos);
        ghost.x = p.x - ghost.width / 2;
        ghost.y = p.y - ghost.height / 2;
    }

    function endDrag() {
        if (!dragging) {
            return;
        }
        dropHandled = false;
        ghost.claimed = false;
        ghost.Drag.drop();
        if (!dropHandled && !ghost.claimed && dragFromFolder) {
            // Dropped outside the popup panel: the app leaves the folder.
            const p = popup.mapFromItem(fl, ghost.x + ghost.width / 2, ghost.y + ghost.height / 2);
            if (p.x < 0 || p.y < 0 || p.x > popup.width || p.y > popup.height) {
                store.removeFromFolder(dragEntry.id);
            } else {
                dropAtEnd();
            }
        }
        dragging = false;
        dragEntry = null;
    }

    // An app was dropped on a top-level cell: onto a folder adds, onto an app makes a folder.
    // Dropped on empty space past the last icon: the icon goes last (in the open folder, or in the grid).
    function dropAtEnd() {
        dropHandled = true;
        if (isOpen && dragFromFolder) {
            const last = items[items.length - 1];
            if (last && last.key !== dragEntry.key) {
                store.reorderInFolder(openId, items.map(e => e.id), dragEntry.id, last.id, true);
            }
            return;
        }
        const keys = host.entries.map(e => e.key).filter(k => k !== dragEntry.key);
        keys.push(dragEntry.key);
        store.setOrder(keys);
    }

    // `zone` is "before" or "after" (the edge of the cell: place the icon there; only with the
    // custom order) or "onto" (the middle: folders).
    function dropOn(target, zone) {
        dropHandled = true;
        if (isOpen && dragFromFolder && items.some(e => e.key === target.key)) {
            // Dropped on another icon of the open folder: place it before or after that one.
            store.reorderInFolder(openId, items.map(e => e.id), dragEntry.id, target.id, zone === "after");
            return;
        }
        if (zone === "before" || zone === "after") {
            const keys = host.entries.map(e => e.key).filter(k => k !== dragEntry.key);
            if (dragFromFolder && dragEntry.id) {
                store.removeFromFolder(dragEntry.id);
            }
            const at = keys.indexOf(target.key);
            keys.splice(at < 0 ? keys.length : at + (zone === "after" ? 1 : 0), 0, dragEntry.key);
            store.setOrder(keys);
            return;
        }
        if (dragEntry.kind === "folder") {
            return;
        }
        if (target.kind === "folder") {
            store.addToFolder(target.folderId, dragEntry.id);
        } else {
            store.createFolder(dragEntry.id, target.id);
        }
    }

    onFolderChanged: if (!folder && openId.length > 0) { openId = ""; }

    // GNOME / Blur my Shell: the backdrop is blurred and dimmed once (ScreenView), and an open
    // folder only blurs the layer on top of it, the app tiles, instead of dimming everything
    // a second time. The sharp tiles are hidden while their blurred copy is shown.
    Item {
        id: dim
        readonly property Item body: fl.host.gridBody
        x: body.x
        y: body.y
        width: body.width
        height: body.height
        opacity: fl.isOpen ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }

        ShaderEffectSource {
            id: tilesCopy
            sourceItem: dim.body
            hideSource: fl.isOpen
            live: fl.isOpen
            visible: false
        }
        FastBlur {
            anchors.fill: parent
            source: tilesCopy
            radius: 48
            transparentBorder: true
            // A light darkening of the blurred tiles only (GridFolderDim), not a black sheet.
            layer.enabled: true
            layer.effect: BrightnessContrast {
                brightness: -effect.configuration.GridFolderDim / 100
            }
            opacity: 0.85
        }

    }

    MouseArea {
        id: outside
        anchors.fill: parent
        enabled: fl.isOpen
        // The panel sits above this area; only clicks outside it close the folder.
        onClicked: mouse => {
            const p = mapToItem(popup, mouse.x, mouse.y);
            if (p.x < 0 || p.y < 0 || p.x > popup.width || p.y > popup.height) {
                fl.close();
            }
        }
    }

    Rectangle {
        id: popup
        // GNOME's folder dialog: three icons per row, at most three rows before it scrolls,
        // its own cell size (the main grid's cells can be very wide).
        readonly property int cols: 3
        readonly property real cw: Math.round(fl.host.tightW * 1.15)
        readonly property real ch: fl.host.tightH + Kirigami.Units.largeSpacing * 2
        readonly property real pad: Kirigami.Units.gridUnit * 1.5
        readonly property int visibleRows: Math.max(1, Math.floor(gridH / ch))
        readonly property real gridW: cols * cw
        readonly property real gridH: Math.min(Math.ceil(fl.items.length / cols) * ch,
                                               Math.min(3 * ch, fl.height * 0.6))

        anchors.centerIn: parent
        width: gridW + 2 * pad
        height: title.height + gridH + 3 * pad
        radius: Kirigami.Units.gridUnit * 1.6
        color: Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g,
                       Kirigami.Theme.backgroundColor.b, effect.configuration.GridFolderOpacity / 100)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
        opacity: fl.isOpen ? 1 : 0
        visible: opacity > 0
        scale: fl.isOpen ? 1 : 0.9
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }

        QQC2.TextField {
            id: title
            anchors.top: parent.top
            anchors.topMargin: popup.pad
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 2 * popup.pad
            horizontalAlignment: TextInput.AlignHCenter
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.8
            selectByMouse: true
            activeFocusOnPress: true
            Keys.onReturnPressed: event => { editingFinished(); event.accepted = true; }
            Keys.onEnterPressed: event => { editingFinished(); event.accepted = true; }
            text: fl.folder ? fl.folder.name : ""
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
            onEditingFinished: {
                const name = text.trim();
                if (fl.folder && name.length > 0 && name !== fl.folder.name) {
                    fl.store.rename(fl.openId, name);
                }
                text = Qt.binding(() => fl.folder ? fl.folder.name : "");
                if (fl.isOpen) { keys.forceActiveFocus(); } else { fl.host.focusSearch(); }
            }
            Keys.onEscapePressed: event => {
                text = Qt.binding(() => fl.folder ? fl.folder.name : "");
                keys.forceActiveFocus();
                event.accepted = true;
            }
            // Down from the name goes into the icons.
            Keys.onDownPressed: event => { keys.forceActiveFocus(); event.accepted = true; }
        }

        GridView {
            id: view
            anchors.top: title.bottom
            anchors.topMargin: popup.pad
            anchors.horizontalCenter: parent.horizontalCenter
            width: popup.gridW
            height: popup.gridH
            cellWidth: popup.cw
            cellHeight: popup.ch
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            model: fl.items
            currentIndex: fl.current
            highlightMoveDuration: 0
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

            delegate: AppCell {
                required property var modelData
                required property int index
                width: view.cellWidth
                height: view.cellHeight
                entry: modelData
                iconSize: fl.host.iconPx
                host: fl.host
                inFolder: true
                selected: fl.current === index
                onHovered: fl.current = index
                onLaunched: fl.host.launchApp(modelData)
                onMenuRequested: scenePos => fl.host.showAppMenu(modelData, scenePos)
            }
        }

        WheelScroller {
            id: scroller
            flickable: view
            notchPx: popup.ch
        }

        OverlayScrollBar {
            flickable: view
            x: view.x + view.width + Kirigami.Units.smallSpacing
            y: view.y
            width: Kirigami.Units.smallSpacing * 1.5
            height: view.height
        }
    }

    Item {
        id: ghost
        // Read by the dock's DropArea (a drop there pins the app); `claimed` tells endDrag() that
        // somebody took the drop, so an app dragged out of a folder onto the dock is not also removed.
        property var entry: fl.dragEntry
        property bool claimed: false
        width: fl.host.iconPx
        height: width
        visible: fl.dragging
        Drag.active: fl.dragging
        Drag.keys: ["vantage-app"]
        Drag.hotSpot.x: width / 2
        Drag.hotSpot.y: height / 2

        Kirigami.Icon {
            anchors.fill: parent
            source: fl.dragEntry ? fl.dragEntry.icon : ""
            opacity: 0.9
        }
    }
}
