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
        const body = folderBody.item;
        // Page keys and the column/page logic belong to the view (the same one the main grid uses).
        if (body && body.navigate(key)) {
            return true;
        }
        switch (key) {
        case Qt.Key_Left: current = Math.max(0, current - 1); break;
        case Qt.Key_Right: current = Math.min(n - 1, current + 1); break;
        case Qt.Key_Up: if (current - popup.cols >= 0) { current -= popup.cols; } break;
        case Qt.Key_Down: if (current + popup.cols < n) { current += popup.cols; } break;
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
        // Or the grid underneath would scroll behind the open folder.
        onWheel: wheel => { wheel.accepted = true; }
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
        // GNOME's folder dialog: three icons per row, at most three rows (the page), its own cell
        // size (the main grid's cells can be very wide). The box first looks at the room there is
        // (the content area, inside the panels and the dock, minus a margin), then picks rows and,
        // if even one row does not fit, a smaller scale for the cells; it is centred in that area.
        readonly property int cols: effect.configuration.GridFolderColumns
        readonly property real pad: Kirigami.Units.gridUnit * 1.5
        readonly property real availW: Math.max(Kirigami.Units.gridUnit * 8, fl.host.areaW - Kirigami.Units.gridUnit * 4)
        // GridFolderWidth > 0 fixes the panel width (percent of the content area); the cells then stretch to it.
        readonly property real wantW: effect.configuration.GridFolderWidth > 0
            ? Math.min(availW, fl.host.areaW * effect.configuration.GridFolderWidth / 100) : 0
        readonly property real availH: Math.max(Kirigami.Units.gridUnit * 8, fl.host.areaH - Kirigami.Units.gridUnit * 4)
        // Preferred cell, before fitting.
        readonly property real cw0: Math.round(fl.host.tightW + Kirigami.Units.largeSpacing * 2)
        // One extra name line of room: the selected tile grows downward to show a long name, and the
        // popup's page clips whatever leaves its last row.
        readonly property real ch0: fl.host.tightH + Kirigami.Units.largeSpacing * 2 + fl.host.labelHeight
        readonly property bool paged: fl.host.paged
        readonly property real dots0: paged && !fl.host.vertical ? fl.host.dotsHeight : 0
        // Fixed parts of the height: padding, name field and (horizontal pages) the dots row.
        readonly property real fixedH: title.height + 3 * pad + dots0
        readonly property int rowsFit: Math.max(1, Math.floor((availH - fixedH) / ch0))
        readonly property int rowsShown: Math.max(1, Math.min(Math.min(3, rowsFit), Math.ceil(fl.items.length / cols)))
        // 1 unless even the chosen rows (or the three columns) are wider/taller than the room.
        readonly property real fit: Math.min(1, (availW - 2 * pad) / (cols * cw0), (availH - fixedH) / (rowsShown * ch0))
        readonly property real cwStretch: wantW > 0 ? Math.max(cw0 * fit, (wantW - 2 * pad) / cols) : cw0 * fit
        readonly property real cw: Math.round(cwStretch)
        readonly property real ch: Math.round(ch0 * fit)
        readonly property real gridW: cols * cw
        readonly property real gridH: rowsShown * ch
        readonly property real dotsH: paged && !fl.host.vertical && fl.items.length > cols * rowsShown ? fl.host.dotsHeight : 0

        x: fl.host.areaX + (fl.host.areaW - width) / 2
        y: fl.host.areaY + (fl.host.areaH - height) / 2
        // Always the configured columns wide, as many rows tall as the apps need (one to three), so a
        // folder with one row is a wide 3x1 dialog and a full one about square.
        width: gridW + 2 * pad
        height: title.height + gridH + dotsH + 3 * pad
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

        // The folder's icons go through the same views as the main grid (PagedGrid / ScrollGrid), so
        // paging, scrolling, direction, dots and the scrollbar behave the same. This is the "host"
        // those views expect, for the folder's list instead of the grid's.
        Item {
            id: folderHost
            readonly property var entries: fl.items
            property int current: fl.current
            onCurrentChanged: if (fl.current !== current) { fl.current = current; }
            Connections {
                target: fl
                function onCurrentChanged() { if (folderHost.current !== fl.current) { folderHost.current = fl.current; } }
            }
            readonly property bool inFolder: true
            readonly property bool vertical: fl.host.vertical
            readonly property bool paged: fl.host.paged
            readonly property int columns: popup.cols
            readonly property int rows: popup.rowsShown
            readonly property int shownColumns: popup.cols
            readonly property real cellW: popup.cw
            readonly property real cellH: popup.ch
            readonly property real iconPx: fl.host.iconPx * popup.fit
            readonly property real tightW: fl.host.tightW * popup.fit
            readonly property real tightH: fl.host.tightH * popup.fit
            readonly property real screenScale: fl.host.screenScale
            readonly property real labelGap: fl.host.labelGap * popup.fit
            readonly property real tilePadding: fl.host.tilePadding * popup.fit
            // Only reserved when the folder has more than one page: PagedGrid takes this off its own
            // height, so a one-page folder got a grid too short by a dots row and cut its cells off.
            readonly property real dotsHeight: popup.dotsH
            readonly property real sideMargin: popup.pad
            readonly property var folderLayer: fl
            function launch(index) { fl.host.launchApp(fl.items[index]); }
            function showAppMenu(entry, scenePos) { fl.host.showAppMenu(entry, scenePos); }
        }
        Loader {
            id: folderBody
            anchors.top: title.bottom
            anchors.topMargin: popup.pad
            anchors.horizontalCenter: parent.horizontalCenter
            width: popup.gridW
            height: popup.gridH + popup.dotsH
            sourceComponent: popup.paged ? folderPaged : folderScroll
        }
        Component {
            id: folderPaged
            PagedGrid { host: folderHost }
        }
        Component {
            id: folderScroll
            ScrollGrid { host: folderHost }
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
            source: fl.dragEntry ? (fl.dragEntry.kind === "folder" ? "folder" : fl.dragEntry.icon) : ""
            opacity: 0.9
        }
    }
}
