/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Draws the real panel/dock windows of this output on top of the overview.
    The effect covers the whole output, so without this the Plasma panel
    disappears while the overview is open. These are live thumbnails of the
    panel windows, not a second dock: they are not clickable.
*/

import QtQuick
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

Item {
    id: mirror

    // Defined by the enclosing ScreenView scope, as for WindowHeap.
    readonly property QtObject screen: KWinComponents.SceneView.screen

    Repeater {
        model: KWinComponents.WindowFilterModel {
            activity: KWinComponents.Workspace.currentActivity
            desktop: KWinComponents.Workspace.currentDesktop
            screenName: mirror.screen.name
            windowModel: KWinComponents.WindowModel {}
            windowType: KWinComponents.WindowFilterModel.Dock
        }

        KWinComponents.WindowThumbnail {
            required property KWinComponents.Window window
            // PanelInOverview TopBar: only a panel along the top edge persists into the overview.
            readonly property bool wanted: effect.configuration.PanelInOverview !== Constants.PanelInOverview.TopBar
                || (window.width >= window.height
                    && window.y - mirror.screen.geometry.y + window.height / 2 < mirror.screen.geometry.height / 2)
            visible: wanted

            wId: window.internalId
            x: window.x - mirror.screen.geometry.x
            y: window.y - mirror.screen.geometry.y
            width: window.width
            height: window.height
        }
    }
}
