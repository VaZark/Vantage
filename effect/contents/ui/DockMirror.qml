/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Draws the real panel/dock windows of this output on top of the overview.
    The effect covers the whole output, so without this the Plasma panel
    disappears while the overview is open. These are live thumbnails of the
    panel windows, not a second dock: they are not clickable.
*/

import QtQuick
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

Item {
    id: mirror

    // True: draw only the panel's background (a rectangle in the theme colour, like the real
    // panel on the desktop, which sits on blurred wallpaper that a thumbnail does not carry) and
    // no widgets. Used for the layer that fades the background in and out with the overview.
    property bool forceFull: false

    // Defined by the enclosing ScreenView scope, as for WindowHeap.
    readonly property QtObject screen: KWinComponents.SceneView.screen

    // Indexes (in the repeater) of the panels hidden under another panel, so two panels on the same
    // spot are not both drawn (see Constants.coveredPanels).
    property var covered: []
    function recompute() {
        const windows = [];
        for (let i = 0; i < panels.count; ++i) {
            windows.push(panels.itemAt(i) ? panels.itemAt(i).window : { x: 0, y: 0, width: 0, height: 0, stackingOrder: -1 });
        }
        covered = Constants.coveredPanels(windows);
    }

    Repeater {
        id: panels
        onItemAdded: mirror.recompute()
        onItemRemoved: mirror.recompute()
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
            required property int index
            Connections {
                target: slot.window
                function onFrameGeometryChanged() { mirror.recompute(); }
                function onStackingOrderChanged() { mirror.recompute(); }
            }
            // PanelInOverview Panel: only the panel on PanelEdge persists into the overview (Auto: the only panel).
            readonly property bool wanted: effect.configuration.PanelInOverview !== Constants.PanelInOverview.Panel
                || Constants.keepPanel(window, mirror.screen.geometry, effect.configuration.PanelEdge,
                                       panels.count - mirror.covered.length)
            // Per view (OverviewPanelBackground / GridPanelBackground): Transparent and Translucent
            // drop the panel's own background and keep only its widgets (the thumbnail is its own
            // mask: the background is the translucent part of the window, the icons and text are
            // the opaque part); Translucent then puts a colour-scheme rectangle behind them.
            readonly property int backgroundMode: effect.gridMode ? effect.configuration.GridPanelBackground
                                                                  : effect.configuration.OverviewPanelBackground
            readonly property bool transparent: backgroundMode !== Constants.PanelBackground.Panel
            readonly property bool translucent: backgroundMode === Constants.PanelBackground.Translucent
            visible: wanted && !mirror.covered.includes(index)
            x: window.x - mirror.screen.geometry.x
            y: window.y - mirror.screen.geometry.y
            width: window.width
            height: window.height

            Rectangle {
                anchors.fill: parent
                visible: mirror.forceFull
                color: Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g,
                               Kirigami.Theme.backgroundColor.b, 0.9)
            }
            // Translucent: the colours of the colour scheme (the window colours Dolphin uses), at
            // PanelBackgroundOpacity, behind the widgets.
            Rectangle {
                anchors.fill: parent
                visible: !mirror.forceFull && slot.translucent
                color: Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g,
                               Kirigami.Theme.backgroundColor.b, effect.configuration.PanelBackgroundOpacity / 100)
            }
            KWinComponents.WindowThumbnail {
                id: thumb
                anchors.fill: parent
                wId: slot.window.internalId
                visible: !mirror.forceFull && !slot.transparent
            }
            ShaderEffectSource {
                id: copy
                sourceItem: thumb
                hideSource: false
                live: true
                visible: false
            }
            // The panel theme draws a thin, nearly opaque line along its edge; the threshold keeps
            // it like a widget, so when the background is dropped it stayed behind as a hairline.
            // The outermost pixels are cut off here (widgets are inset from the edge by more).
            Item {
                anchors.fill: parent
                anchors.margins: Constants.PanelEdgeTrim
                clip: true
                visible: !mirror.forceFull && slot.transparent
                ThresholdMask {
                    x: -Constants.PanelEdgeTrim
                    y: -Constants.PanelEdgeTrim
                    width: slot.width
                    height: slot.height
                    source: copy
                    maskSource: copy
                    threshold: effect.configuration.PanelTransparencyCutoff / 100
                    spread: 0.04
                }
            }
        }
    }
}
