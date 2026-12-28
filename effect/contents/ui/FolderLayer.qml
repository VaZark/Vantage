/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

import "constants.js" as Constants

// Folder state and drag and drop for one output's grid. An open folder has no view of its own:
// AppGrid shows `items` in place of its app list. Cells talk to this through `host.folderLayer`,
// and it draws only the ghost of a dragged icon.
Item {
    id: fl

    property var host
    readonly property var store: effect.folderStore
    readonly property bool foldersOn: store.active

    // Open folder.
    property string openId: ""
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

    // The new contents come in as the grid itself does (GridAnimation) each time it swaps between its
    // own list and a folder's. A full-height slide is too much for that, so the Slide choices fade.
    readonly property int anim: {
        const chosen = effect.configuration.GridAnimation;
        const slides = chosen === Constants.GridAnimation.SlideUp || chosen === Constants.GridAnimation.SlideDown;
        return slides ? Constants.GridAnimation.Fade : chosen;
    }
    property real phase: 1
    readonly property var look: Constants.gridEntrance(anim, phase)
    onIsOpenChanged: if (anim !== Constants.GridAnimation.None && effect.transitions.appGridMs > 0) { swap.restart(); }
    NumberAnimation {
        id: swap
        target: fl
        property: "phase"
        from: 0
        to: 1
        duration: effect.transitions.appGridMs
        easing.type: effect.transitions.easing
    }

    signal closed(string id)

    anchors.fill: parent
    z: 10

    function openFolder(id) {
        openId = id;
    }

    function close() {
        const id = openId;
        if (id.length > 0) {
            openId = "";
            closed(id);
        }
    }

    // A folder left with fewer than two apps dissolves under the view.
    onFolderChanged: if (!folder) { close(); }

    // Holding a dragged icon opens a folder or goes back (GridDragFolderDelay). The new view puts
    // other things under the pointer (the header takes the first row's place), so until the icon
    // has really moved nothing else is held open, and a release does what the hold was for.
    property point heldAt
    property bool settled: true
    property point dragPos

    function openUnderDrag(id) {
        settled = false;
        heldAt = dragPos;
        openFolder(id);
        host.current = 0;
    }

    function closeUnderDrag() {
        settled = false;
        heldAt = dragPos;
        close();
    }

    function beginDrag(entry, scenePos) {
        if (dragging) {
            return;
        }
        dragEntry = entry;
        settled = true;
        dragging = true;
        moveDrag(scenePos);
    }

    function moveDrag(scenePos) {
        const p = fl.mapFromItem(null, scenePos);
        ghost.x = p.x - ghost.width / 2;
        ghost.y = p.y - ghost.height / 2;
        dragPos = p;
        if (!settled && Math.hypot(p.x - heldAt.x, p.y - heldAt.y) > host.iconPx / 2) {
            settled = true;
        }
    }

    // A drop that nothing takes changes nothing.
    function endDrag() {
        if (!dragging) {
            return;
        }
        if (settled) {
            ghost.Drag.drop();
        } else if (isOpen) {
            dropAtEnd();
        } else if (dragEntry.kind === "app") {
            store.removeFromFolder(dragEntry.id);
        }
        dragging = false;
        dragEntry = null;
    }

    // The dragged icon was dropped on the open folder's header.
    function removeDragged() {
        if (isOpen && dragEntry) {
            store.removeFromFolder(dragEntry.id);
        }
    }

    // Dropped on empty space past the last icon: the icon goes last (in the open folder, or in the grid).
    function dropAtEnd() {
        if (isOpen) {
            const last = items[items.length - 1];
            if (!last || last.key !== dragEntry.key) {
                store.placeInFolder(openId, items.map(e => e.id), dragEntry.id, last ? last.id : "", true);
            }
            return;
        }
        placeInGrid(host.entries.length, null);
    }

    // Top level: before or after `target`, or last without one. An app still in a folder leaves it.
    function placeInGrid(fallback, target, after) {
        const keys = host.entries.map(e => e.key).filter(k => k !== dragEntry.key);
        const at = target ? keys.indexOf(target.key) : -1;
        keys.splice(at < 0 ? fallback : at + (after ? 1 : 0), 0, dragEntry.key);
        store.setOrder(keys, dragEntry.kind === "app" ? dragEntry.id : "");
    }

    // `zone` is "before" or "after" (the edge of the cell: place the icon there) or "onto" (the
    // middle: folders). Inside a folder there is only before and after.
    function dropOn(target, zone) {
        if (isOpen) {
            store.placeInFolder(openId, items.map(e => e.id), dragEntry.id, target.id, zone === "after");
            return;
        }
        if (zone === "before" || zone === "after") {
            placeInGrid(host.entries.length, target, zone === "after");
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

    // Follows the drag from here: the cell that started it goes away when a folder opens or
    // closes mid-drag. A PointHandler only takes a passive grab, so clicks and swipes are unaffected.
    PointHandler {
        onPointChanged: if (active && fl.dragging) { fl.moveDrag(point.scenePosition); }
        onActiveChanged: if (!active) { fl.endDrag(); }
    }

    Item {
        id: ghost
        // Read by the dock's DropArea: a drop there pins the app.
        property var entry: fl.dragEntry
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
