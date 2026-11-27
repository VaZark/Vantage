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

    readonly property Item grid: windowGrid

    readonly property int placement: effect.configuration.Placement
    readonly property bool vertical: placement === Constants.Placement.Left
        || placement === Constants.Placement.Right
    readonly property bool stripShown: effect.configuration.ShowWorkspaces
    readonly property real stripSize: stripShown ? strip.thickness : 0

    Keys.forwardTo: [windowGrid]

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
    }

    WindowGrid {
        id: windowGrid
        x: layout.placement === Constants.Placement.Left ? layout.stripSize : 0
        y: layout.placement === Constants.Placement.Top ? layout.stripSize : 0
        width: layout.width - (layout.vertical ? layout.stripSize : 0)
        height: layout.height - (layout.vertical ? 0 : layout.stripSize)
        windowModel: stackModel
        desktop: KWinComponents.Workspace.currentDesktop
    }
}
