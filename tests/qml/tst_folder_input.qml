// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui" as Ui

// An open folder: where a dragged icon may be dropped, page markers, and the page shown when
// the grid swaps between its own list and a folder's.
Item {
    id: root
    width: 800
    height: 600

    // What the components read from the running effect.
    property var removed: []
    property var renamed: []
    property var effect: ({
        configuration: { GridAnimation: 0, GridDragPageDelay: 50, GridDragFolderDelay: 0, GridPageMarkers: false, GridSwipeThreshold: 25,
                         GridFlickVelocity: 0,
                         GridLabelSize: 100, GridHighlightAccent: false, ScrollSpeed: 100, ScrollNatural: false },
        folderStore: {
            active: true,
            bare: id => id,
            folderById: id => id === "f" ? { id: "f", name: "F", apps: [] } : null,
            removeFromFolder: id => root.removed.push(id),
            rename: (id, name) => root.renamed.push(name)
        },
        claimTap: () => {},
        transitions: { appGridMs: 100, easing: Easing.Linear }
    })

    QtObject {
        id: fakeHost
        property var appMap: ({})
        property var entries: []
        property real iconPx: 48
    }
    Ui.FolderLayer {
        id: layer
        host: fakeHost
    }
    Ui.FolderHeader {
        id: header
        folderLayer: layer
        width: 600
        height: implicitHeight
        onDone: elsewhere.forceActiveFocus()
    }
    // Stands for the search field, which takes the keyboard back.
    Item {
        id: elsewhere
    }

    QtObject {
        id: pagedHost
        property var entries: []
        property int current: 0
        property bool vertical: false
        property bool inFolder: false
        property int columns: 2
        property int rows: 2
        property int shownColumns: 2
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
        property var folderLayer: null
    }
    Ui.PagedGrid {
        id: paged
        y: 200
        width: 200
        height: 220
        host: pagedHost
    }

    Ui.PageMarker {
        id: marker
        x: 700
        width: 40
        height: 600
        available: true
        dragTurns: true
    }
    SignalSpy {
        id: turns
        target: marker
        signalName: "activated"
    }

    Item {
        id: dragged
        x: 400
        y: 500
        width: 10
        height: 10
        Drag.keys: ["vantage-app"]
    }

    TestCase {
        name: "FolderInput"
        when: windowShown

        function apps(n) {
            return Array.from({ length: n }, (_, i) => ({ kind: "app", key: "app:" + i, id: String(i), name: "A" + i, icon: "" }));
        }

        function dragTo(x, y) {
            layer.beginDrag({ kind: "app", key: "app:a", id: "a", icon: "" }, Qt.point(x, y));
            wait(20);
            layer.moveDrag(Qt.point(x, y + 1));
            layer.endDrag();
        }

        function test_only_a_drop_on_the_header_takes_an_app_out_of_a_folder() {
            layer.openFolder("f");
            root.removed = [];
            dragTo(300, 450);
            compare(root.removed.length, 0);
            dragTo(300, header.height / 2);
            compare(root.removed, ["a"]);
            layer.close();
            verify(!layer.isOpen);
        }

        function test_the_name_is_saved_by_enter_and_dropped_by_escape() {
            layer.openFolder("f");
            root.renamed = [];
            header.edit();
            keyClick(Qt.Key_X);
            keyClick(Qt.Key_Return);
            compare(root.renamed, ["x"]);
            header.edit();
            keyClick(Qt.Key_Y);
            keyClick(Qt.Key_Escape);
            compare(root.renamed, ["x"]);
            verify(!header.editing);
            verify(layer.isOpen);
            layer.close();
        }

        function test_back_leaves_the_folder() {
            layer.openFolder("f");
            mouseClick(header, 20, header.height / 2);
            verify(!layer.isOpen);
        }

        function test_opening_and_leaving_a_folder_animates() {
            for (const swap of [() => layer.openFolder("f"), () => layer.close()]) {
                swap();
                verify(layer.phase < 1);
                tryCompare(layer, "phase", 1);
            }
        }

        function test_no_grid_animation_means_the_folder_just_appears() {
            tryCompare(layer, "phase", 1);
            const config = root.effect.configuration;
            root.effect = Object.assign({}, root.effect, { configuration: Object.assign({}, config, { GridAnimation: 7 }) });
            layer.openFolder("f");
            compare(layer.phase, 1);
            layer.close();
            compare(layer.phase, 1);
            root.effect = Object.assign({}, root.effect, { configuration: config });
        }

        function test_a_new_list_shows_the_page_of_the_selection() {
            const list = paged.children[0];
            pagedHost.entries = apps(12);
            pagedHost.current = 4;
            tryCompare(list, "contentX", 200);
            pagedHost.entries = apps(8);
            pagedHost.current = 4;
            tryCompare(list, "contentX", 200);
            pagedHost.entries = apps(12);
            pagedHost.current = 0;
            tryCompare(list, "contentX", 0);
        }

        function test_a_drag_resting_on_a_marker_turns_pages() {
            dragged.Drag.active = true;
            dragged.x = 715;
            tryVerify(() => turns.count >= 2);
            dragged.x = 400;
            const left = turns.count;
            wait(150);
            compare(turns.count, left);
            dragged.Drag.active = false;
        }
    }
}
