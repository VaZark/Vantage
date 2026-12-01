/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import ".."
import "../constants.js" as Constants

// GNOME style: workspace strip on the Placement edge, windows of the current
// workspace in the remaining area.
Item {
    id: layout

    readonly property Item body: overview

    readonly property int placement: effect.configuration.Placement
    readonly property bool vertical: placement === Constants.Placement.Left
        || placement === Constants.Placement.Right
    readonly property bool boxed: effect.configuration.WorkspaceBoxes
    // The strip is optional next to the boxes: WorkspaceThumbnailScale -1 hides it with boxes on.
    readonly property int scaleSetting: effect.configuration.WorkspaceThumbnailScaleAuto ? -1 : effect.configuration.WorkspaceThumbnailScale
    readonly property bool stripShown: effect.configuration.ShowWorkspaces
        && Constants.stripScale(scaleSetting, boxed, effect.configuration.ShowStripWithBoxes) > 0
    readonly property bool dotsShown: (stripShown || boxed) && effect.configuration.ShowWorkspaceDots
    readonly property real dotsSize: dotsShown ? dots.dotSize + Kirigami.Units.largeSpacing * 2 : 0
    readonly property real stripSize: (stripShown ? strip.thickness : 0) + dotsSize

    Keys.forwardTo: [overview]

    KWinComponents.WindowModel {
        id: stackModel
    }

    WorkspaceStrip {
        id: strip
        visible: layout.stripShown
        windowModel: stackModel
        vertical: layout.vertical
        width: layout.vertical ? thickness : layout.width
        height: layout.vertical ? layout.height : thickness
        x: layout.placement === Constants.Placement.Right ? layout.width - width : 0
        y: layout.placement === Constants.Placement.Bottom ? layout.height - height : 0
        opacity: effect.transitions.opacity("strip")
        transform: TransitionSlide { element: "strip"; edge: layout.placement; distance: layout.vertical ? strip.width : strip.height }
    }

    // Workspace dots sit on the inner side of the strip.
    WorkspaceDots {
        id: dots
        visible: layout.dotsShown
        vertical: layout.vertical
        width: layout.vertical ? layout.dotsSize : layout.width
        height: layout.vertical ? layout.height : layout.dotsSize
        x: layout.placement === Constants.Placement.Left ? layout.stripSize - layout.dotsSize
            : layout.placement === Constants.Placement.Right ? layout.width - layout.stripSize : 0
        y: layout.placement === Constants.Placement.Top ? layout.stripSize - layout.dotsSize
            : layout.placement === Constants.Placement.Bottom ? layout.height - layout.stripSize : 0
        opacity: effect.transitions.opacity("dots")
    }

    OverviewBody {
        id: overview
        x: layout.placement === Constants.Placement.Left ? layout.stripSize : 0
        y: layout.placement === Constants.Placement.Top ? layout.stripSize : 0
        width: layout.width - (layout.vertical ? layout.stripSize : 0)
        height: layout.height - (layout.vertical ? 0 : layout.stripSize)
        windowModel: stackModel
        desktop: KWinComponents.Workspace.currentDesktop
        boxed: layout.boxed
        boxesVertical: layout.vertical
    }
}
