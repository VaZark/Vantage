/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Structure adapted from KWin's Cube effect (Vlad Zahorodnii, GPL-2.0-only OR GPL-3.0-only).
*/

import QtQuick
import org.kde.kwin as KWinComponents

KWinComponents.SceneEffect {
    id: effect

    property bool activated: false
    readonly property int animationDuration: effect.configuration.TransitionMs

    // Held as a property to keep the component alive and clean it up afterwards.
    property var mainDelegate: Qt.createComponent("ScreenView.qml")
    delegate: mainDelegate

    KWinComponents.ShortcutHandler {
        name: "GnomifyOverview"
        text: "Toggle Gnomify Overview"
        sequence: "Meta+G"
        onActivated: effect.toggle()
    }

    Timer {
        id: deactivateTimer
        interval: effect.animationDuration
        onTriggered: effect.visible = false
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
        activated = false;
        deactivateTimer.start();
    }
}
