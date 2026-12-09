/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// How much of this output the panels (dock windows) cover on each edge, in pixels,
// so content can stay clear of the DockMirror. Zero when PanelInOverview is Hidden; with Panel only the panel on PanelEdge counts.
Item {
    id: insets

    readonly property QtObject screen: KWinComponents.SceneView.screen
    readonly property bool onePanelOnly: effect.configuration.PanelInOverview === Constants.PanelInOverview.Panel
    readonly property bool active: effect.configuration.PanelInOverview !== Constants.PanelInOverview.Hidden
    property real topInset: 0
    property real bottomInset: 0
    property real leftInset: 0
    property real rightInset: 0

    function update() {
        let t = 0, b = 0, l = 0, r = 0;
        const g = screen.geometry;
        // The same panels DockMirror draws: one that another panel covers is not counted.
        const wins = [];
        for (let i = 0; i < docks.count; ++i) {
            const item = docks.itemAt(i);
            wins.push(item && item.win ? item.win : { x: 0, y: 0, width: 0, height: 0, stackingOrder: -1 });
        }
        const covered = Constants.coveredPanels(wins);
        for (let i = 0; active && i < wins.length; ++i) {
            const w = wins[i];
            if (w.width === 0 || covered.includes(i)) {
                continue;
            }
            const x0 = w.x - g.x, y0 = w.y - g.y;
            // Panel: only the panel on PanelEdge is shown over the overview.
            if (insets.onePanelOnly && !Constants.keepPanel(w, g, effect.configuration.PanelEdge, wins.length - covered.length)) {
                continue;
            }
            if (w.width >= w.height) {
                if (y0 + w.height / 2 < g.height / 2) { t = Math.max(t, y0 + w.height); } else { b = Math.max(b, g.height - y0); }
            } else {
                if (x0 + w.width / 2 < g.width / 2) { l = Math.max(l, x0 + w.width); } else { r = Math.max(r, g.width - x0); }
            }
        }
        topInset = t; bottomInset = b; leftInset = l; rightInset = r;
    }

    onActiveChanged: update()

    Repeater {
        id: docks
        onCountChanged: insets.update()
        model: KWinComponents.WindowFilterModel {
            activity: KWinComponents.Workspace.currentActivity
            desktop: KWinComponents.Workspace.currentDesktop
            screenName: insets.screen.name
            windowModel: KWinComponents.WindowModel {}
            windowType: KWinComponents.WindowFilterModel.Dock
        }
        delegate: Item {
            required property KWinComponents.Window window
            readonly property var win: window
            Connections {
                target: window
                function onFrameGeometryChanged() { insets.update(); }
            }
            Component.onCompleted: insets.update()
        }
    }
}
