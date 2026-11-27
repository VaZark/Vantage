/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Draws the real panel/dock windows of this output on top of the overview.
    The effect covers the whole output, so without this the Plasma panel
    disappears while the overview is open. These are live thumbnails of the
    panel windows, not a second dock: they are not clickable.
*/

import QtQuick
import Qt5Compat.GraphicalEffects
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

        Item {
            id: slot
            required property KWinComponents.Window window
            // PanelInOverview TopBar: only a panel along the top edge persists into the overview.
            readonly property bool wanted: effect.configuration.PanelInOverview !== Constants.PanelInOverview.TopBar
                || (window.width >= window.height
                    && window.y - mirror.screen.geometry.y + window.height / 2 < mirror.screen.geometry.height / 2)
            // Per view (OverviewPanelTransparent / GridPanelTransparent): drop the panel's own
            // background and keep only its widgets. The thumbnail is its own mask: the background
            // is the translucent part of the window, the icons and text are the opaque part.
            readonly property bool transparent: effect.gridMode ? effect.configuration.GridPanelTransparent
                                                                 : effect.configuration.OverviewPanelTransparent
            visible: wanted
            x: window.x - mirror.screen.geometry.x
            y: window.y - mirror.screen.geometry.y
            width: window.width
            height: window.height

            KWinComponents.WindowThumbnail {
                id: thumb
                anchors.fill: parent
                wId: slot.window.internalId
                visible: !slot.transparent
            }
            ShaderEffectSource {
                id: copy
                sourceItem: thumb
                hideSource: false
                live: true
                visible: false
            }
            ThresholdMask {
                anchors.fill: parent
                visible: slot.transparent
                source: copy
                maskSource: copy
                threshold: effect.configuration.PanelTransparencyCutoff / 100
                spread: 0.04
            }
        }
    }
}
