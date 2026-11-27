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
    animationDuration: effect.animationDuration
    padding: Kirigami.Units.largeSpacing
    focus: true

    Component.onCompleted: ready = true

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
