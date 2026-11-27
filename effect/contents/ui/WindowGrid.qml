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

    // The same logic as KWin's own Window View / Overview (windowview/Main.qml): `organized`
    // flips on open and back off on close and the heap itself animates every window between
    // its real place and its slot; the delegate's partialActivationFactor follows with a short
    // animation. The window thumbnails live in a full-screen item (contentItemParent), so the
    // real positions are screen coordinates and nothing has to be corrected for where the heap
    // sits (the old origin shift made windows start centred and then jump into place).
    property bool ready: false
    // Only the grid of the current workspace flies its windows in and out. The others (the
    // neighbour boxes of the carousel) put their windows straight into their slots, as in KWin's
    // Overview (`animationEnabled: ... mainBackground.current`), so a window of another
    // workspace never pops up at its real place and then flies into its box.
    property bool animated: true
    organized: ready && (effect.activated || !animated)
    animationEnabled: ready && animated
    animationDuration: effect.transitions.overviewMs
    padding: Kirigami.Units.largeSpacing
    focus: true

    Component.onCompleted: ready = true

    // The parent of the window thumbnails: the overview content item of the ScreenView (it is
    // full screen, so real window positions are screen coordinates, and it fades and hides with
    // the overview), else the top of the scene.
    readonly property Item screenRoot: {
        let item = heap;
        while (item.parent && item.objectName !== "overviewContent") {
            item = item.parent;
        }
        return item;
    }

    // Extra displacement from the caller (workspace switch slide). Do not set `transform` on a WindowGrid.
    property point shift: Qt.point(0, 0)
    transform: Translate { x: heap.shift.x; y: heap.shift.y }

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

    delegate: WindowHeapDelegate {
        id: delegate
        windowHeap: heap
        // Screen coordinates only while the windows fly in or out; at rest (and in the other
        // boxes) the thumbnails live in the heap, so they follow the box's scale, fade and slide.
        contentItemParent: heap.animated && (effect.progress < 1 || !effect.activated) ? heap.screenRoot : heap
        partialActivationFactor: heap.organized ? 1 : 0
        Behavior on partialActivationFactor {
            enabled: heap.animated
            SequentialAnimation {
                PropertyAction { target: delegate; property: "gestureInProgress"; value: true }
                NumberAnimation { duration: effect.transitions.overviewMs; easing.type: effect.transitions.easing }
                PropertyAction { target: delegate; property: "gestureInProgress"; value: false }
            }
        }
        opacity: 1 - downGestureProgress
        onDownGestureTriggered: window.closeWindow()

        TapHandler {
            acceptedPointerTypes: PointerDevice.Generic | PointerDevice.Pen
            acceptedButtons: Qt.MiddleButton
            onTapped: window.closeWindow()
        }
    }

    onActivated: effect.deactivate()
}
