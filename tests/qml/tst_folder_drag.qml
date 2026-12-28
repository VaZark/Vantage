// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui" as Ui
import "../../effect/contents/ui/Folders.js" as Folders

// Real pointer drags over the grid's own cells, with the list swapping between the grid and a
// folder mid-drag (GridDragFolderDelay).
Item {
    id: root
    width: 800
    height: 600

    readonly property int delay: 100
    property bool scrolling: false
    // Extra apps after a and b, to fill more pages.
    property var more: []
    property var effect: ({
        configuration: { GridAnimation: 7, GridDragPageDelay: 0, GridDragFolderDelay: root.delay, GridPageMarkers: false,
                         GridSwipeThreshold: 25, GridFlickVelocity: 0, GridLabelSize: 100, GridHighlightAccent: false,
                         ScrollSpeed: 100, ScrollNatural: false },
        folderStore: store,
        claimTap: () => {},
        transitions: { appGridMs: 0, easing: Easing.Linear }
    })

    QtObject {
        id: store
        property bool active: true
        property var folders: []
        property var order: []
        function bare(id) { return Folders.bare(id); }
        function folderById(id) { return folders.find(f => f.id === id) || null; }
        function setOrder(keys, appId) {
            order = keys;
            if (appId) {
                folders = Folders.without(folders, appId, "");
            }
        }
        function placeInFolder(id, shown, appId, targetId, after) {
            folders = Folders.placed(folders, id, shown, appId, targetId, after);
        }
        function removeFromFolder(appId) { folders = Folders.without(folders, appId, ""); }
        function addToFolder(id, appId) { placeInFolder(id, folderById(id).apps, appId, "", true); }
        function createFolder() {}
    }

    function app(id) {
        return { kind: "app", key: "app:" + id, id: id, name: id, icon: "" };
    }

    // The top level: the apps in no folder, then the folders.
    readonly property var gridEntries: {
        const inside = [].concat(...store.folders.map(f => f.apps));
        return ["a", "b"].concat(more).filter(id => inside.indexOf(id) < 0).map(app)
            .concat(store.folders.map(f => ({ kind: "folder", key: "folder:" + f.id, folderId: f.id, name: f.id, icons: [] })));
    }

    Item {
        id: gridHost
        width: 800
        height: 500
        y: 100
        readonly property var appMap: {
            const map = {};
            for (const id of ["a", "b", "c", "d", "e", "f", "g"]) {
                map[id] = root.app(id);
            }
            return map;
        }
        readonly property var entries: layer.isOpen ? layer.items : root.gridEntries
        readonly property bool inFolder: layer.isOpen
        readonly property var folderLayer: layer
        property int current: 0
        property bool vertical: root.scrolling
        property int columns: 6
        property int rows: 2
        property int shownColumns: 6
        property real cellW: 100
        property real cellH: 100
        property real tightW: 90
        property real tightH: 90
        property real iconPx: 48
        property real labelGap: 4
        property real tilePadding: 8
        property real screenScale: 1
        property real sideMargin: 20
        property real dotsHeight: 20
        function launch() {}
        function showAppMenu() {}

        Loader {
            id: body
            // As in AppGrid: an open folder's header takes the room the first row had.
            y: layer.isOpen ? header.height : 0
            width: 600
            height: 220
            sourceComponent: root.scrolling ? scrollGrid : pagedGrid
        }
        Component {
            id: pagedGrid
            Ui.PagedGrid { host: gridHost }
        }
        Component {
            id: scrollGrid
            Ui.ScrollGrid { host: gridHost }
        }
        Ui.FolderLayer {
            id: layer
            host: gridHost
        }
    }
    Ui.FolderHeader {
        id: header
        y: gridHost.y
        visible: layer.isOpen
        folderLayer: layer
        width: 600
        height: 60
    }

    TestCase {
        name: "FolderDrag"
        when: windowShown

        property var defaults
        function initTestCase() { defaults = root.effect; }

        function configure(changes) {
            root.effect = Object.assign({}, defaults, { configuration: Object.assign({}, defaults.configuration, changes) });
        }

        // Top level is a, b, then folders one (c d e) and two (f g), in cells 100 px wide.
        function init() {
            mouseRelease(root, 790, 590);
            layer.close();
            root.scrolling = false;
            root.more = [];
            root.effect = defaults;
            store.folders = [{ id: "one", apps: ["c", "d", "e"] }, { id: "two", apps: ["f", "g"] }];
            store.order = [];
            gridHost.current = 0;
            wait(50);
        }

        function cell(i, part) {
            return Qt.point(i * 100 + 100 * (part === undefined ? 0.5 : part), gridHost.y + body.y + 45);
        }

        function pick(i) {
            const from = cell(i);
            mousePress(root, from.x, from.y);
            mouseMove(root, from.x + 20, from.y + 20);
            mouseMove(root, from.x + 30, from.y + 30);
            verify(layer.dragging);
        }

        function moveTo(p) {
            mouseMove(root, p.x, p.y + 1);
            mouseMove(root, p.x, p.y);
        }

        function drop(p) {
            mouseRelease(root, p.x, p.y);
            verify(!layer.dragging);
        }

        function holdOverFolder(i, id) {
            // Away first: right after a hold the icon has to travel before the next one counts.
            moveTo(Qt.point(700, 400));
            moveTo(cell(i));
            tryCompare(layer, "openId", id);
            wait(50);
        }

        // Also over the fourth tile of the grid's first row (folder "two").
        readonly property point onHeader: Qt.point(350, 130)

        function holdOverHeader() {
            moveTo(onHeader);
            tryCompare(layer, "openId", "");
            wait(50);
        }

        function members() {
            return JSON.stringify(store.folders.map(f => f.apps));
        }

        function test_holding_an_app_over_a_folder_opens_it_and_drops_inside() {
            pick(0);
            holdOverFolder(2, "one");
            moveTo(cell(0, 0.2));
            drop(cell(0, 0.2));
            compare(members(), JSON.stringify([["a", "c", "d", "e"], ["f", "g"]]));
        }

        function test_releasing_without_moving_after_the_folder_opened_drops_there() {
            pick(0);
            holdOverFolder(2, "one");
            drop(cell(2));
            compare(store.folders[0].apps.indexOf("a") >= 0, true);
        }

        function test_holding_over_the_header_goes_back_and_the_drop_places_the_app() {
            layer.openFolder("one");
            wait(50);
            pick(0);
            holdOverHeader();
            compare(members(), JSON.stringify([["c", "d", "e"], ["f", "g"]]), "hovering changes nothing");
            moveTo(cell(0, 0.1));
            drop(cell(0, 0.1));
            compare(members(), JSON.stringify([["d", "e"], ["f", "g"]]));
            compare(store.order.slice(0, 2), ["app:c", "app:a"]);
        }

        function test_from_one_folder_to_another() {
            layer.openFolder("one");
            wait(50);
            pick(0);
            holdOverHeader();
            holdOverFolder(3, "two");
            moveTo(cell(1, 0.8));
            drop(cell(1, 0.8));
            compare(members(), JSON.stringify([["d", "e"], ["f", "g", "c"]]));
        }

        function test_jitter_after_going_back_opens_nothing() {
            layer.openFolder("one");
            wait(50);
            pick(0);
            holdOverHeader();
            moveTo(Qt.point(onHeader.x + 2, onHeader.y + 1));
            wait(root.delay * 3);
            compare(layer.openId, "");
            drop(Qt.point(790, 590));
        }

        function test_releasing_where_it_was_held_to_go_back_takes_the_app_out() {
            layer.openFolder("one");
            wait(50);
            pick(0);
            holdOverHeader();
            drop(onHeader);
            compare(members(), JSON.stringify([["d", "e"], ["f", "g"]]));
        }

        function test_releasing_where_a_folder_opened_adds_it_even_under_the_header() {
            pick(0);
            moveTo(Qt.point(250, 115));
            tryCompare(layer, "openId", "one");
            wait(50);
            drop(Qt.point(250, 115));
            verify(store.folders[0].apps.indexOf("a") >= 0);
        }

        function test_only_the_middle_of_a_folder_opens_it() {
            pick(0);
            moveTo(cell(2, 0.1));
            wait(root.delay * 3);
            verify(!layer.isOpen);
            drop(Qt.point(790, 590));
        }

        function test_a_dragged_folder_opens_nothing() {
            pick(2);
            moveTo(cell(3));
            wait(root.delay * 3);
            verify(!layer.isOpen);
            drop(Qt.point(790, 590));
        }

        function test_scrolling_grid_in_and_out_of_a_folder() {
            root.scrolling = true;
            wait(50);
            pick(0);
            holdOverFolder(2, "one");
            const view = body.item.children[0];
            compare(view.contentY, view.originY);
            holdOverHeader();
            holdOverFolder(3, "two");
            moveTo(cell(1, 0.8));
            compare(view.contentY, view.originY);
            drop(cell(1, 0.8));
            compare(members(), JSON.stringify([["c", "d", "e"], ["f", "g", "a"]]));
        }

        function test_the_drag_survives_turning_several_pages() {
            root.more = Array.from({ length: 40 }, (_, i) => "m" + i);
            configure({ GridDragPageDelay: 50 });
            wait(50);
            pick(0);
            const list = body.item.children[0];
            // The marker fades in once the drag starts.
            wait(300);
            moveTo(Qt.point(610, gridHost.y + 100));
            tryCompare(list, "contentX", 3 * 600);
            moveTo(cell(0, 0.1));
            drop(cell(0, 0.1));
            verify(store.order.indexOf("app:a") > 30);
        }

        function test_never() {
            configure({ GridDragFolderDelay: 0 });
            pick(0);
            moveTo(cell(2));
            wait(root.delay * 3);
            verify(!layer.isOpen);
            drop(Qt.point(790, 590));
        }
    }
}
