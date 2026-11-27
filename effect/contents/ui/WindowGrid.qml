/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Thin wrapper around KWin's own WindowHeap (org.kde.kwin.private.effects,
    SPDX-FileCopyrightText: 2021 Vlad Zahorodnii, 2022 ivan tkachenko, GPL-2.0-or-later).
    The model and options follow the per-desktop heap in KWin's Overview effect
    (src/plugins/overview/Main.qml, 2021 Vlad Zahorodnii, 2023 Niccolo Venerandi).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents
import org.kde.kwin.private.effects

// Window grid for one virtual desktop on one output.
WindowHeap {
    id: heap

    required property KWinComponents.WindowModel windowModel
    required property KWinComponents.VirtualDesktop desktop
    property string filter: ""
    // False: the grid holds no windows (used while the workspace boxes show them).
    property bool shown: true

    // WindowHeap needs `organized` at creation; flip it once the heap exists
    // so the windows animate from their real place into the grid.
    property bool ready: false
    organized: ready
    animationEnabled: ready
    // While the overview opens or closes the transition drives the windows (Transitions.windowsZoom);
    // afterwards the heap animates relayouts (window closed, grid resized).
    animationDuration: effect.progress < 1 ? 0 : effect.animationDuration
    padding: Kirigami.Units.largeSpacing
    focus: true

    Component.onCompleted: ready = true

    // WindowHeap flies each window from its real screen position to its grid
    // slot, but it measures real positions from the heap's own layout origin,
    // not from the screen. When the heap sits below a search bar or beside a
    // strip, windows would start displaced by that offset (and seem to grow
    // only downward or sideways). The slot at the end sits `origin` px from
    // the screen origin; shifting the heap by -origin * (1 - zoom) makes the
    // whole path a straight line from the real window to the slot.
    // Extra displacement from the caller (workspace switch slide). Do not set `transform` on a WindowGrid.
    property point shift: Qt.point(0, 0)
    // Re-measured on every progress tick; the parent's mapping excludes this item's own transform.
    readonly property point origin: {
        effect.progress;
        return parent ? parent.mapToItem(null, x + padding, y + padding) : Qt.point(0, 0);
    }
    readonly property real zoomLeft: 1 - effect.partialActivationFactor
    transform: [
        Translate { x: -heap.origin.x * heap.zoomLeft; y: -heap.origin.y * heap.zoomLeft },
        Translate { x: heap.shift.x; y: heap.shift.y }
    ]

    model: !shown ? null : filterModel

    property KWinComponents.WindowFilterModel filterModel: KWinComponents.WindowFilterModel {
        activity: KWinComponents.Workspace.currentActivity
        desktop: heap.desktop
        screenName: targetScreen.name
        windowModel: heap.windowModel
        filter: heap.filter
        minimizedWindows: true
        windowType: ~KWinComponents.WindowFilterModel.Dock &
                    ~KWinComponents.WindowFilterModel.Desktop &
                    ~KWinComponents.WindowFilterModel.Notification &
                    ~KWinComponents.WindowFilterModel.CriticalNotification
    }

    onActivated: effect.deactivate()
}
