/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import ".."

// COSMIC style: flat, windows only. No workspace strip.
// Layout interface (shared by all layouts): the properties below plus Keys forwarding.
Item {
    id: layout

    readonly property Item body: overview

    Keys.forwardTo: [overview]

    KWinComponents.WindowModel {
        id: stackModel
    }

    OverviewBody {
        id: overview
        anchors.fill: parent
        anchors.margins: Kirigami.Units.gridUnit * 2
        windowModel: stackModel
        desktop: KWinComponents.Workspace.currentDesktop
    }
}
