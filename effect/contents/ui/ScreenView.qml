/*
    SPDX-License-Identifier: GPL-2.0-or-later

    The blurred wallpaper backdrop follows KWin's Overview effect
    (src/plugins/overview/Main.qml, SPDX-FileCopyrightText: 2021 Vlad Zahorodnii,
    2023 Niccolo Venerandi, GPL-2.0-or-later).
*/

import QtQuick
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// Per-output view. WindowHeap (via WindowGrid) resolves `targetScreen` and
// `effect` by name from this scope, as it does inside KWin's Overview.
FocusScope {
    id: root
    focus: true

    readonly property QtObject targetScreen: KWinComponents.SceneView.screen
    readonly property int backgroundMode: effect.configuration.WorkspaceBackground

    // Move to the next (+1) or previous (-1) workspace, wrapping around.
    function switchDesktop(delta) {
        const desktops = KWinComponents.Workspace.desktops;
        const current = desktops.indexOf(KWinComponents.Workspace.currentDesktop);
        if (current < 0 || desktops.length === 0) {
            return;
        }
        KWinComponents.Workspace.currentDesktop = desktops[(current + delta + desktops.length) % desktops.length];
    }

    // Backdrop: blurred wallpaper, a flat colour, or just a dim layer.
    Item {
        anchors.fill: parent
        opacity: effect.progress

        Loader {
            id: wallpaperLoader
            anchors.fill: parent
            active: root.backgroundMode === Constants.WorkspaceBackground.Wallpaper
            sourceComponent: Item {
                // The current workspace's wallpaper; on a workspace switch the
                // new one fades in over the previous one before the blur. The
                // blur covers the unblurred copy underneath it.
                Item {
                    id: backgroundItem
                    anchors.fill: parent

                    readonly property var currentDesktop: KWinComponents.Workspace.currentDesktop
                    onCurrentDesktopChanged: {
                        previous.desktop = front.desktop;
                        front.desktop = currentDesktop;
                        front.opacity = 0;
                        fade.restart();
                    }

                    WorkspaceWallpaper {
                        id: previous
                        anchors.fill: parent
                        desktop: null
                        Component.onCompleted: desktop = KWinComponents.Workspace.currentDesktop
                    }
                    WorkspaceWallpaper {
                        id: front
                        anchors.fill: parent
                        desktop: null
                        Component.onCompleted: desktop = KWinComponents.Workspace.currentDesktop
                    }
                    NumberAnimation {
                        id: fade
                        target: front
                        property: "opacity"
                        to: 1
                        duration: effect.animationDuration > 0 ? 300 : 0
                        easing.type: Easing.OutCubic
                    }
                }
                FastBlur {
                    anchors.fill: parent
                    source: backgroundItem
                    radius: 64
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Kirigami.Theme.backgroundColor
            opacity: root.backgroundMode === Constants.WorkspaceBackground.Wallpaper ? 0.7
                : root.backgroundMode === Constants.WorkspaceBackground.Flat ? 1.0 : 0.5
        }

        TapHandler {
            onTapped: effect.deactivate()
        }
    }

    // Everything on top of the backdrop. Fade and Zoom fade it in; Slide also
    // moves it in from the Placement edge. Zoom's window motion comes from
    // WindowHeap through effect.partialActivationFactor.
    Item {
        id: content
        width: parent.width
        height: parent.height
        opacity: effect.progress * (1 - root.searchFade)
        visible: !effect.gridMode

        readonly property real slide: effect.transition === Constants.Transition.Slide ? 1 - effect.progress : 0
        x: effect.configuration.Placement === Constants.Placement.Left ? -slide * width * 0.2
            : effect.configuration.Placement === Constants.Placement.Right ? slide * width * 0.2 : 0
        y: effect.configuration.Placement === Constants.Placement.Top ? -slide * height * 0.2
            : effect.configuration.Placement === Constants.Placement.Bottom ? slide * height * 0.2 : 0

        Loader {
            id: layoutLoader
            anchors.fill: parent
            focus: !effect.gridMode && !effect.searchView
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
    }

    // The panel above the overview (option PanelInOverview: Hidden or Overlay).
    Loader {
        anchors.fill: parent
        z: 100
        active: effect.configuration.PanelInOverview === Constants.PanelInOverview.Overlay
        opacity: effect.progress
        sourceComponent: DockMirror {}
    }

    // Search view: crossfades over the overview body while a query is typed.
    property real searchFade: effect.searchView ? 1 : 0
    Behavior on searchFade {
        NumberAnimation { duration: effect.animationDuration > 0 ? 200 : 0; easing.type: Easing.OutCubic }
    }
    Loader {
        id: searchLoader
        anchors.fill: parent
        z: 50
        active: !effect.gridMode && (effect.searchView || root.searchFade > 0)
        focus: effect.searchView
        opacity: root.searchFade * effect.progress
        source: "SearchView.qml"
    }

    Loader {
        id: gridLoader
        anchors.fill: parent
        active: effect.gridMode
        focus: effect.gridMode
        opacity: effect.progress
        source: "AppGrid.qml"
    }

    WheelHandler {
        property int wheelDelta: 0
        acceptedDevices: PointerDevice.Mouse
        onWheel: event => {
            wheelDelta += (event.inverted ? -1 : 1) * (event.angleDelta.y ? event.angleDelta.y : -event.angleDelta.x);
            while (wheelDelta >= 120) {
                wheelDelta -= 120;
                root.switchDesktop(-1);
            }
            while (wheelDelta <= -120) {
                wheelDelta += 120;
                root.switchDesktop(1);
            }
        }
    }

    Keys.priority: Keys.AfterItem
    Keys.forwardTo: [effect.gridMode ? gridLoader.item : effect.searchView ? null : layoutLoader.item]
    Keys.onPressed: event => {
        if (effect.gridMode) {
            return;
        }
        if (event.key === Qt.Key_PageUp) {
            switchDesktop(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageDown) {
            switchDesktop(1);
            event.accepted = true;
        }
    }
    Keys.onEscapePressed: {
        if (effect.gridMode) {
            effect.deactivate();
        } else if (effect.searchText.length > 0) {
            effect.searchText = "";
        } else {
            effect.deactivate();
        }
    }
}
