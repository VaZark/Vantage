/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import ".."
import "../constants.js" as Constants

// COSMIC style: flat, windows only. No workspace strip.
// Layout interface (shared by all layouts): the properties below plus Keys forwarding.
Item {
    id: layout

    readonly property Item body: overview

    readonly property int placement: effect.configuration.Placement
    readonly property bool vertical: placement === Constants.Placement.Left
        || placement === Constants.Placement.Right
    readonly property bool dotsShown: effect.configuration.ShowWorkspaceDots
    readonly property real dotsSize: dotsShown ? dots.dotSize + Kirigami.Units.largeSpacing * 2 : 0

    Keys.forwardTo: [overview]

    KWinComponents.WindowModel {
        id: stackModel
    }

    // Small indicator on the Placement edge (Cosmic has no strip).
    WorkspaceDots {
        id: dots
        visible: layout.dotsShown
        vertical: layout.vertical
        width: layout.vertical ? layout.dotsSize : layout.width
        height: layout.vertical ? layout.height : layout.dotsSize
        x: layout.placement === Constants.Placement.Right ? layout.width - width : 0
        y: layout.placement === Constants.Placement.Bottom ? layout.height - height : 0
        opacity: effect.transitions.opacity("dots")
    }

    OverviewBody {
        id: overview
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.gridUnit * 2 + (layout.placement === Constants.Placement.Left ? layout.dotsSize : 0)
        anchors.rightMargin: Kirigami.Units.gridUnit * 2 + (layout.placement === Constants.Placement.Right ? layout.dotsSize : 0)
        anchors.topMargin: Kirigami.Units.gridUnit * 2 + (layout.placement === Constants.Placement.Top ? layout.dotsSize : 0)
        anchors.bottomMargin: Kirigami.Units.gridUnit * 2 + (layout.placement === Constants.Placement.Bottom ? layout.dotsSize : 0)
        windowModel: stackModel
        desktop: KWinComponents.Workspace.currentDesktop
    }
}
