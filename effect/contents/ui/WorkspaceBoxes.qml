/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// GNOME 40+ style workspace carousel: the current workspace is a large box in
// the middle, its neighbours peek in from the sides (from top and bottom when
// `vertical`). Changing workspace slides the row. Boxes beyond the neighbours
// get no window grid (see docs/decisions/0016-workspace-boxes.md).
Item {
    id: boxes

    required property KWinComponents.WindowModel windowModel
    property bool vertical: false
    // The window grid of the current box, for keyboard navigation.
    readonly property Item currentGrid: {
        const item = repeater.itemAt(currentIndex);
        return item ? item.grid.item : null;
    }

    readonly property var desktops: KWinComponents.Workspace.desktops
    readonly property int currentIndex: desktops.indexOf(KWinComponents.Workspace.currentDesktop)
    readonly property real aspect: targetScreen.geometry.width / targetScreen.geometry.height
    readonly property real scaleFactor: effect.configuration.WorkspaceBoxScale / 100
    readonly property real spacing: effect.configuration.WorkspaceBoxSpacing
    // The whole overview in this item's coordinates, which a box of a set size is taken from.
    property rect room: Qt.rect(0, 0, width, height)
    readonly property var area: ({ x: 0, y: 0, width: width, height: height })
    readonly property var fit: effect.configuration.WorkspaceBoxScaleAuto
        ? Constants.fillBox(area, aspect, vertical, spacing, Kirigami.Units.largeSpacing)
        : Constants.fitBox(room, area, aspect, scaleFactor)
    readonly property rect currentRect: Qt.rect(fit.x, fit.y, fit.width, fit.height)
    readonly property real boxWidth: fit.width
    readonly property real boxHeight: fit.height
    readonly property real step: (vertical ? boxHeight : boxWidth) + spacing

    // As the overview closes the current box grows until its wallpaper fills the whole output,
    // so the wallpaper flows to the screen edges and into the desktop (and the other way round
    // when it opens), as in KWin's own overview. `expand` is 0 when open, 1 when closed.
    readonly property real expand: 1 - effect.overviewVal
    // Where this item sits on the output (re-read as the overview animates).
    // mapToItem is not reactive, so this is refreshed by hand: on every step of the animation and
    // whenever the item or the layout around it moves or is resized. The very first value used
    // to be taken before the layout had put the item below the top panel; the full-screen box was
    // then drawn that much too low for a frame (the panel's height) before it zoomed out.
    property point origin: Qt.point(0, 0)
    function refreshOrigin() {
        origin = mapToItem(null, 0, 0);
    }
    Connections {
        target: effect
        function onProgressChanged() { boxes.refreshOrigin(); }
    }
    onXChanged: refreshOrigin()
    onYChanged: refreshOrigin()
    onWidthChanged: refreshOrigin()
    onHeightChanged: refreshOrigin()
    onParentChanged: refreshOrigin()
    Component.onCompleted: {
        refreshOrigin();
        Qt.callLater(refreshOrigin);
    }
    // The layout around (panel insets, dock reserve) can still change just after the item exists
    // without this item moving relative to its parent: look again for the first half second.
    Timer {
        property int ticks: 0
        interval: 16
        repeat: true
        running: true
        onTriggered: {
            boxes.refreshOrigin();
            if (++ticks > 30) {
                stop();
            }
        }
    }

    // Fractional index of the box in the middle; animated, so the row slides.
    property real position: currentIndex
    Behavior on position {
        NumberAnimation {
            duration: effect.transitions.switchSlides ? effect.transitions.switchMs : 0
            easing.type: Easing.OutCubic
        }
    }

    // Not while windows fly in from their real positions (Zoom/Gnome): they start outside the boxes.
    clip: effect.partialActivationFactor >= 1

    Repeater {
        id: repeater
        model: boxes.desktops

        WorkspaceBox {
            id: box
            required property int index
            required property var modelData

            readonly property real offset: index - boxes.position
            readonly property real distance: Math.min(Math.abs(offset), 1)

            desktop: modelData
            windowModel: boxes.windowModel
            backgroundMode: effect.configuration.WorkspaceBackground
            live: Math.abs(offset) < Constants.WorkspaceBox.LiveRange
            visible: Math.abs(offset) < Constants.WorkspaceBox.LiveRange + 1

            readonly property real grow: box.current ? boxes.expand : 0
            steadyX: boxes.currentRect.x + (boxes.vertical ? 0 : offset * boxes.step)
            steadyY: boxes.currentRect.y + (boxes.vertical ? offset * boxes.step : 0)
            steadyWidth: boxes.boxWidth
            steadyHeight: boxes.boxHeight
            width: boxes.boxWidth + (targetScreen.geometry.width - boxes.boxWidth) * grow
            height: boxes.boxHeight + (targetScreen.geometry.height - boxes.boxHeight) * grow
            x: (boxes.currentRect.x + (boxes.vertical ? 0 : offset * boxes.step)) * (1 - grow) - boxes.origin.x * grow
            y: (boxes.currentRect.y + (boxes.vertical ? offset * boxes.step : 0)) * (1 - grow) - boxes.origin.y * grow
            scale: 1 - (1 - Constants.WorkspaceBox.NeighbourScale) * distance
            // The neighbours of the carousel are overview furniture: they are gone by the time the
            // overview is half closed, so no ghost of another workspace is left beside the windows.
            opacity: (1 - (1 - Constants.WorkspaceBox.NeighbourOpacity) * distance)
                     * (box.current ? 1 : Math.min(1, effect.progress * 2))
            z: dragging ? 100 : -distance
        }
    }
}
