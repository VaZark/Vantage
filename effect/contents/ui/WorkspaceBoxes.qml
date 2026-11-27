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
    // Largest screen-shaped box that fits the area at the configured scale.
    readonly property real boxWidth: Math.max(1, Math.min(width * scaleFactor, height * scaleFactor * aspect))
    readonly property real boxHeight: boxWidth / aspect
    readonly property real step: (vertical ? boxHeight : boxWidth) + spacing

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

            width: boxes.boxWidth
            height: boxes.boxHeight
            x: (boxes.width - width) / 2 + (boxes.vertical ? 0 : offset * boxes.step)
            y: (boxes.height - height) / 2 + (boxes.vertical ? offset * boxes.step : 0)
            scale: 1 - (1 - Constants.WorkspaceBox.NeighbourScale) * distance
            opacity: 1 - (1 - Constants.WorkspaceBox.NeighbourOpacity) * distance
            z: dragging ? 100 : -distance
        }
    }
}
