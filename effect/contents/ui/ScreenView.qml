/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

// Per-output view. WindowHeap (via WindowGrid) resolves `targetScreen` and
// `effect` by name from this scope, as it does inside KWin's Overview.
FocusScope {
    id: root
    focus: true

    readonly property QtObject targetScreen: KWinComponents.SceneView.screen

    KWinComponents.WindowModel {
        id: stackModel
    }

    Rectangle {
        anchors.fill: parent
        color: Kirigami.Theme.backgroundColor
        opacity: 0.85 * effect.progress

        TapHandler {
            onTapped: effect.deactivate()
        }
    }

    WindowGrid {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.gridUnit * 2
        windowModel: stackModel
        desktop: KWinComponents.Workspace.currentDesktop
    }

    Keys.onEscapePressed: effect.deactivate()
}
