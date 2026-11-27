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
        // SearchPlacement: the bar floats over the edge it is placed on and is centred along it
        // (horizontally for Top / Bottom, vertically for Left / Right). It is an overlay on its
        // own axis: it does not take space from the workspaces / windows below it.
        readonly property int place: effect.configuration.SearchPlacement
        readonly property bool side: place === Constants.SearchPlacement.Left || place === Constants.SearchPlacement.Right
        z: 10
        anchors.top: place === Constants.SearchPlacement.Top ? parent.top : undefined
        anchors.bottom: place === Constants.SearchPlacement.Bottom ? parent.bottom : undefined
        anchors.left: place === Constants.SearchPlacement.Left ? parent.left : undefined
        anchors.right: place === Constants.SearchPlacement.Right ? parent.right : undefined
        anchors.horizontalCenter: side ? undefined : parent.horizontalCenter
        anchors.verticalCenter: side ? parent.verticalCenter : undefined
        // Breathing room from the (mirrored) panel and the screen edge.
        anchors.topMargin: Kirigami.Units.gridUnit * 1.5
        anchors.bottomMargin: Kirigami.Units.gridUnit * 0.5
        width: visible ? (side ? Kirigami.Units.gridUnit * 16 : Math.min(parent.width, Kirigami.Units.gridUnit * 22)) : 0
        height: visible ? implicitHeight : 0
        opacity: effect.transitions.opacity("search")
        scale: effect.transitions.scale("search")
    }

    WindowGrid {
        id: windowGrid
        anchors.fill: parent
        // The workspace boxes use the whole area (the search floats over its edge). A plain window
        // grid has no empty margin of its own, so it keeps clear of the bar.
        readonly property real clear: body.boxed || !searchBar.visible ? 0
            : (searchBar.side ? searchBar.width : searchBar.height + Kirigami.Units.gridUnit * 2)
        anchors.topMargin: searchBar.place === Constants.SearchPlacement.Top ? clear : 0
        anchors.bottomMargin: searchBar.place === Constants.SearchPlacement.Bottom ? clear : 0
        anchors.leftMargin: searchBar.place === Constants.SearchPlacement.Left ? clear : 0
        anchors.rightMargin: searchBar.place === Constants.SearchPlacement.Right ? clear : 0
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
