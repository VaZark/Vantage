/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Results list as in KWin's Overview effect (src/plugins/overview/Main.qml,
    SPDX-FileCopyrightText: 2021 Vlad Zahorodnii, 2023 Niccolo Venerandi, GPL-2.0-or-later).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.milou as Milou

// KRunner results (apps, files, calculator ...) through Plasma's Milou model.
Item {
    id: results

    readonly property alias view: milouView
    Keys.forwardTo: [milouView]

    Milou.ResultsView {
        id: milouView
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 30)

        // Bind the query only after init, or the model makes its own RunnerManager.
        property bool initialized: false
        queryString: initialized ? effect.searchText : ""
        Component.onCompleted: initialized = true

        onActivated: effect.deactivate()
    }
}
