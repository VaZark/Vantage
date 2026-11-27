/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// Search bar, window grid and search results for one workspace. Every layout
// places one of these; it is the part they share.
Item {
    id: body

    required property KWinComponents.WindowModel windowModel
    property KWinComponents.VirtualDesktop desktop: KWinComponents.Workspace.currentDesktop
    readonly property alias grid: windowGrid
    // Only in SearchMode Windows: in View mode the search view takes over (SearchView.qml).
    readonly property bool searching: effect.configuration.ShowSearch && effect.searchText.length > 0
        && effect.configuration.SearchMode === Constants.SearchMode.Windows
    // Workspace boxes instead of one shared window grid (set by the layout).
    // While searching, the shared grid of the current workspace takes over.
    property bool boxed: false
    property bool boxesVertical: false
    readonly property bool showBoxes: boxed && !searching

    Keys.forwardTo: [boxesLoader.item ? boxesLoader.item.currentGrid : null, windowGrid, searchBar.field, resultsLoader.item]

    SearchBar {
        id: searchBar
        visible: effect.configuration.ShowSearch
        // SearchPlacement: a bar above or below the windows, or a narrow column at their side.
        readonly property int place: effect.configuration.SearchPlacement
        readonly property bool side: place === Constants.SearchPlacement.Left || place === Constants.SearchPlacement.Right
        anchors.top: place === Constants.SearchPlacement.Bottom ? undefined : parent.top
        anchors.bottom: place === Constants.SearchPlacement.Bottom ? parent.bottom : undefined
        // Breathing room below the (mirrored) top panel, same as the app grid's search field.
        anchors.topMargin: place === Constants.SearchPlacement.Bottom ? 0 : Kirigami.Units.gridUnit * 1.5
        anchors.bottomMargin: place === Constants.SearchPlacement.Bottom ? Kirigami.Units.gridUnit * 0.5 : 0
        anchors.left: place === Constants.SearchPlacement.Right ? undefined : parent.left
        anchors.right: place === Constants.SearchPlacement.Left ? undefined : parent.right
        width: side ? (visible ? Kirigami.Units.gridUnit * 16 : 0) : parent.width
        height: visible ? implicitHeight : 0
        opacity: effect.transitions.opacity("search")
        scale: effect.transitions.scale("search")
    }

    WindowGrid {
        id: windowGrid
        anchors.top: searchBar.place === Constants.SearchPlacement.Top ? searchBar.bottom : parent.top
        anchors.left: searchBar.place === Constants.SearchPlacement.Left ? searchBar.right : parent.left
        anchors.right: searchBar.place === Constants.SearchPlacement.Right ? searchBar.left : parent.right
        anchors.bottom: searchBar.place === Constants.SearchPlacement.Bottom ? searchBar.top : parent.bottom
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
