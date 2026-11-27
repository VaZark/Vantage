/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Structure adapted from KWin's Cube effect (Vlad Zahorodnii, GPL-2.0-only OR GPL-3.0-only).
*/

import QtQuick
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

KWinComponents.SceneEffect {
    id: effect

    property bool activated: false
    readonly property int transition: effect.configuration.Transition
    readonly property int animationDuration: transition === Constants.Transition.None ? 0 : effect.configuration.TransitionMs

    // 0 -> 1 while the overview opens, 1 -> 0 while it closes. Drives backdrop and chrome.
    property real progress: activated ? 1 : 0
    Behavior on progress {
        NumberAnimation { duration: effect.animationDuration; easing.type: Easing.OutCubic }
    }

    // Interface expected by KWin's WindowHeap/WindowHeapDelegate, which look these
    // up on `effect` (in KWin's own Overview they live on the C++ effect).
    // With Zoom the heap interpolates windows from their real place into the grid.
    readonly property real partialActivationFactor: transition === Constants.Transition.Zoom ? progress : 1
    // The drag-out-of-screen signals and checkItem*OutOfScreen() already exist on SceneEffect.
    property bool gestureInProgress: false

    // Shared by every output's search field.
    property string searchText: ""

    // Held as a property to keep the component alive and clean it up afterwards.
    property var mainDelegate: Qt.createComponent("ScreenView.qml")
    delegate: mainDelegate

    KWinComponents.ShortcutHandler {
        name: "GnomifyOverview"
        text: "Toggle Gnomify Overview"
        sequence: "Meta+Shift+G"
        onActivated: effect.toggle()
    }

    // Bare Super. Needs Plasma's launcher to give up Meta: scripts/super-takeover.py.
    // State-based instead of timer-based, so a single press never waits.
    KWinComponents.ShortcutHandler {
        name: "GnomifySuper"
        text: "Gnomify Super key"
        sequence: "Meta"
        onActivated: effect.superPressed()
    }

    // Open-only, so the KWin script can open the overview without ever toggling it shut.
    KWinComponents.ShortcutHandler {
        name: "GnomifyOverviewOpen"
        text: "Open Gnomify Overview"
        sequence: ""
        onActivated: effect.activate()
    }

    Timer {
        id: deactivateTimer
        interval: effect.animationDuration
        onTriggered: effect.visible = false
    }

    function superPressed() {
        runSuperAction(activated ? effect.configuration.SuperDoubleAction
                                 : effect.configuration.SuperTapAction);
    }

    function runSuperAction(action) {
        if (action === Constants.SuperAction.Overview) {
            toggle();
        } else if (action === Constants.SuperAction.Grid) {
            // The app grid lands in its own branch; until then the second press just closes.
            if (typeof effect.openGrid === "function") {
                effect.openGrid();
            } else {
                deactivate();
            }
        }
    }

    function toggle() {
        if (activated) {
            deactivate();
        } else {
            activate();
        }
    }

    function activate() {
        if (activated || deactivateTimer.running) {
            return;
        }
        visible = true;
        activated = true;
    }

    function deactivate() {
        if (!activated) {
            return;
        }
        searchText = "";
        activated = false;
        deactivateTimer.start();
    }
}
