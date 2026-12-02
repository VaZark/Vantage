/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// The workspaces of the overview: boxes or the window grid of one workspace, and the inline search
// results. The layout places it among the other elements.
Item {
    id: body

    required property KWinComponents.WindowModel windowModel
    property KWinComponents.VirtualDesktop desktop: KWinComponents.Workspace.currentDesktop
    readonly property alias grid: windowGrid
    // The search bar's text field, which the layout owns; keys the grids leave go there.
    property Item searchField: null
    // Only in SearchMode Windows: in View mode the search view takes over (SearchView.qml).
    readonly property bool searching: effect.configuration.ShowSearch && effect.searchText.length > 0
        && effect.configuration.SearchMode === Constants.SearchMode.Windows
    // Workspace boxes instead of one shared window grid (set by the layout).
    // While searching, the shared grid of the current workspace takes over.
    property bool boxed: false
    property bool boxesVertical: false
    readonly property bool showBoxes: boxed && !searching
    // The whole overview in this item's coordinates, which the boxes take their size from.
    property rect room: Qt.rect(0, 0, width, height)
    // What visibly shows the workspace: the current box, else all of this item.
    readonly property rect contentRect: boxesLoader.item ? boxesLoader.item.currentRect : Qt.rect(0, 0, width, height)

    Keys.forwardTo: [boxesLoader.item ? boxesLoader.item.currentGrid : null, windowGrid, searchField, resultsLoader.item]

    WindowGrid {
        id: windowGrid
        anchors.fill: parent
        windowModel: body.windowModel
        desktop: body.desktop
        filter: body.searching ? effect.searchText : ""
        shown: !body.showBoxes
        opacity: effect.transitions.opacity("windows") * effect.transitions.switchOpacity
        scale: effect.transitions.scale("windows")
        shift: Qt.point(effect.transitions.switchVertical ? 0 : effect.transitions.switchOffset(windowGrid.width),
                        effect.transitions.switchVertical ? effect.transitions.switchOffset(windowGrid.height) : 0)
    }

    Loader {
        id: boxesLoader
        active: body.showBoxes
        anchors.fill: windowGrid
        sourceComponent: WorkspaceBoxes {
            windowModel: body.windowModel
            vertical: body.boxesVertical
            room: body.room
        }
    }

    // Windows match first; KRunner results appear only when no window does.
    Loader {
        id: resultsLoader
        active: body.searching && windowGrid.count === 0
        anchors.fill: windowGrid
        anchors.margins: Kirigami.Units.largeSpacing
        sourceComponent: SearchResults {}
    }
}
