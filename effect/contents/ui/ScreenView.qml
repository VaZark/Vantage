/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// Per-output view. WindowHeap (via WindowGrid) resolves `targetScreen` and
// `effect` by name from this scope, as it does inside KWin's Overview.
FocusScope {
    id: root
    focus: true

    readonly property QtObject targetScreen: KWinComponents.SceneView.screen

    Rectangle {
        anchors.fill: parent
        color: Kirigami.Theme.backgroundColor
        opacity: 0.85 * effect.progress

        TapHandler {
            onTapped: effect.deactivate()
        }
    }

    Loader {
        id: layoutLoader
        anchors.fill: parent
        focus: true
        source: {
            switch (effect.configuration.Layout) {
            case Constants.Layout.Cosmic:
                return "layouts/CosmicLayout.qml";
            case Constants.Layout.Side:
                return "layouts/SideLayout.qml";
            case Constants.Layout.Gnome:
            default:
                return "layouts/GnomeLayout.qml";
            }
        }
    }

    Keys.forwardTo: [layoutLoader.item]
    Keys.onEscapePressed: {
        if (effect.searchText.length > 0) {
            effect.searchText = "";
        } else {
            effect.deactivate();
        }
    }
}
