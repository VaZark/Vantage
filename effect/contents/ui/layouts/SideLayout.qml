/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import ".."
import "../constants.js" as Constants

// Side style: always a vertical workspace column, on the right when Placement
// is Right and on the left otherwise (Top, Bottom, Left).
Item {
    id: layout

    readonly property Item body: overview

    readonly property bool onRight: effect.configuration.Placement === Constants.Placement.Right
    readonly property bool boxed: effect.configuration.WorkspaceBoxes
    readonly property int scaleSetting: effect.configuration.WorkspaceThumbnailScaleAuto ? -1 : effect.configuration.WorkspaceThumbnailScale
    readonly property bool stripShown: effect.configuration.ShowWorkspaces
        && Constants.stripScale(scaleSetting, boxed, effect.configuration.ShowStripWithBoxes) > 0
    readonly property real stripSize: stripShown ? strip.thickness : 0

    Keys.forwardTo: [overview]

    KWinComponents.WindowModel {
        id: stackModel
    }

    WorkspaceStrip {
        id: strip
        visible: layout.stripShown
        windowModel: stackModel
        vertical: true
        width: thickness
        height: layout.height
        x: layout.onRight ? layout.width - width : 0
        opacity: effect.transitions.opacity("strip")
        transform: TransitionSlide {
            element: "strip"
            edge: layout.onRight ? Constants.Placement.Right : Constants.Placement.Left
            distance: strip.width
        }
    }

    OverviewBody {
        id: overview
        x: layout.onRight ? 0 : layout.stripSize
        width: layout.width - layout.stripSize
        height: layout.height
        windowModel: stackModel
        desktop: KWinComponents.Workspace.currentDesktop
        boxed: layout.boxed
    }
}
