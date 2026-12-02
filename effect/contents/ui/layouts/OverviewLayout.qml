/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import ".."
import "../constants.js" as Constants

// The overview: the workspaces in the middle, and the thumbnail strip, search bar and workspace dots
// each on the edge their position names, docked in the order of OverviewStack
// (docs/decisions/0041-layout-order.md).
Item {
    id: layout

    readonly property bool vertical: effect.configuration.WorkspaceOrientation === Constants.WorkspaceOrientation.Vertical
    readonly property var spec: Constants.overviewStack(effect.configuration)
    readonly property var order: spec.order
    readonly property var edges: Constants.overviewEdges(effect.configuration)
    readonly property bool boxed: effect.configuration.WorkspaceBoxes
    readonly property int scaleSetting: effect.configuration.WorkspaceThumbnailScaleAuto ? -1 : effect.configuration.WorkspaceThumbnailScale
    readonly property bool stripShown: effect.configuration.ShowWorkspaces && Constants.stripScale(scaleSetting, boxed) > 0
    readonly property int stripEdge: edges[Constants.OverviewElement.Thumbnails]
    readonly property bool stripSide: Constants.isSide(stripEdge)
    readonly property int searchEdge: edges[Constants.OverviewElement.Search]
    // On a side the search bar is a narrow column.
    readonly property bool searchSide: Constants.isSide(searchEdge)
    readonly property int dotsEdge: edges[Constants.OverviewElement.Dots]
    readonly property real unit: Kirigami.Units.gridUnit
    readonly property bool dotsShown: effect.configuration.ShowWorkspaceDots
    readonly property var shown: [stripShown, effect.configuration.ShowSearch, dotsShown].map(Number)
    readonly property var searchGaps: Constants.searchGaps(order, edges, shown, unit, Kirigami.Units.largeSpacing)
    readonly property var sizes: [
        stripShown ? strip.thickness : 0,
        !effect.configuration.ShowSearch ? 0 : searchSide ? unit * 16 : searchBar.implicitHeight + searchGaps.above + searchGaps.below,
        dotsShown ? dots.dotSize + effect.configuration.WorkspaceDotsGap * 2 : 0
    ]
    readonly property var placed: Constants.border(order, edges, sizes, width, height, spec.margins)
    readonly property rect stripRect: toRect(Constants.centred(placed.rects[Constants.OverviewElement.Thumbnails], stripEdge,
                                                               width, height))
    readonly property rect bodyRect: toRect(placed.rest)
    readonly property var searchRect: {
        const band = Constants.centred(placed.rects[Constants.OverviewElement.Search], searchEdge, width, height);
        return Constants.searchRect(!searchSide, band, searchSide ? unit * 16 : Math.min(band.width, unit * 22),
                                    searchBar.implicitHeight, searchGaps.above);
    }
    // Dots next to the workspaces hug the box, which does not fill all of what is left.
    readonly property var dotsRect: {
        const element = Constants.OverviewElement.Dots;
        if (Constants.nextOnEdge(order, edges, shown, element) >= 0) {
            return Constants.centred(placed.rects[element], dotsEdge, width, height);
        }
        const box = overview.contentRect;
        const content = { x: bodyRect.x + box.x, y: bodyRect.y + box.y, width: box.width, height: box.height };
        return Constants.dotsBand(dotsEdge, content, sizes[element], spec.margins[element].after);
    }

    function toRect(r) {
        return Qt.rect(r.x, r.y, r.width, r.height);
    }

    Keys.forwardTo: [overview]

    KWinComponents.WindowModel {
        id: stackModel
    }

    WorkspaceStrip {
        id: strip
        visible: layout.stripShown
        windowModel: stackModel
        vertical: layout.stripSide
        x: layout.stripRect.x
        y: layout.stripRect.y
        width: layout.stripRect.width
        height: layout.stripRect.height
        opacity: effect.transitions.opacity("strip")
        transform: TransitionSlide { element: "strip"; edge: layout.stripEdge; distance: layout.stripSide ? strip.width : strip.height }
    }

    SearchBar {
        id: searchBar
        visible: effect.configuration.ShowSearch
        z: 10
        x: layout.searchRect.x
        y: layout.searchRect.y
        width: layout.searchRect.width
        height: layout.searchRect.height
        opacity: effect.transitions.opacity("search")
        scale: effect.transitions.scale("search")
    }

    OverviewBody {
        id: overview
        x: layout.bodyRect.x
        y: layout.bodyRect.y
        width: layout.bodyRect.width
        height: layout.bodyRect.height
        windowModel: stackModel
        desktop: KWinComponents.Workspace.currentDesktop
        boxed: layout.boxed
        boxesVertical: layout.vertical
        room: Qt.rect(-x, -y, layout.width, layout.height)
        searchField: searchBar.field
    }

    WorkspaceDots {
        id: dots
        z: 11
        visible: layout.dotsShown
        vertical: Constants.isSide(layout.dotsEdge)
        x: layout.dotsRect.x
        y: layout.dotsRect.y
        width: layout.dotsRect.width
        height: layout.dotsRect.height
        opacity: effect.transitions.opacity("dots")
    }
}
