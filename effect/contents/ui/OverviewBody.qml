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

    Keys.forwardTo: [windowGrid, searchBar.field, resultsLoader.item]

    SearchBar {
        id: searchBar
        visible: effect.configuration.ShowSearch
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: visible ? implicitHeight : 0
    }

    WindowGrid {
        id: windowGrid
        anchors.top: searchBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        windowModel: body.windowModel
        desktop: body.desktop
        filter: body.searching ? effect.searchText : ""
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
