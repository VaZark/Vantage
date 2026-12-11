// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui" as Ui

// Pointer input around an open folder: the wheel and a drag resting on a page marker.
Item {
    id: root
    width: 800
    height: 600

    // What the components read from the running effect.
    property var effect: ({
        configuration: { GridDragPageDelay: 50, GridFolderDim: 0, GridFolderOpacity: 50, GridFolderColumns: 3,
                         GridFolderWidth: 0, ScrollSpeed: 100, ScrollNatural: false },
        folderStore: {
            active: true,
            folderById: id => id === "f" ? { id: "f", name: "F", apps: [] } : null
        },
        claimTap: () => {}
    })

    property int wheeled: 0
    WheelHandler {
        target: null
        onWheel: root.wheeled++
    }
    Item {
        anchors.fill: parent
        WheelHandler {
            onWheel: root.wheeled++
        }
    }

    Item {
        id: fakeHost
        anchors.fill: parent
        visible: false
        property bool paged: false
        property bool vertical: true
        property var appMap: ({})
        property real areaX: 0
        property real areaY: 0
        property real areaW: 800
        property real areaH: 600
        property real tightW: 80
        property real tightH: 80
        property real iconPx: 48
        property real labelHeight: 16
        property real labelGap: 4
        property real tilePadding: 8
        property real screenScale: 1
        property real dotsHeight: 20
        property Item gridBody: Item {}
        function focusSearch() {}
    }

    Ui.FolderLayer {
        id: layer
        host: fakeHost
    }

    Ui.PageMarker {
        id: marker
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
        y: 300
        width: 10
        height: 10
        Drag.keys: ["vantage-app"]
    }

    TestCase {
        name: "FolderInput"
        when: windowShown

        function test_wheel_stays_off_the_grid_behind_an_open_folder() {
            layer.openFolder("f");
            root.wheeled = 0;
            mouseWheel(root, 700, 40, 0, -120);
            compare(root.wheeled, 0);
            layer.close();
            mouseWheel(root, 700, 40, 0, -120);
            verify(root.wheeled > 0);
        }

        function test_a_drag_resting_on_a_marker_turns_pages() {
            dragged.Drag.active = true;
            dragged.x = 15;
            tryVerify(() => turns.count >= 2);
            dragged.x = 400;
            const left = turns.count;
            wait(150);
            compare(turns.count, left);
            dragged.Drag.active = false;
        }
    }
}
