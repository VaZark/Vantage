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
import "Tints.js" as Tints

// Per-output view. WindowHeap (via WindowGrid) resolves `targetScreen` and
// `effect` by name from this scope, as it does inside KWin's Overview.
FocusScope {
    id: root
    focus: true

    // KWin creates one view per output only while it really runs the effect, so main.qml counts them
    // to know the effect is shown (it cannot tell from `visible`: KWin refuses silently, see viewCount).
    Component.onCompleted: effect.viewCount++
    Component.onDestruction: if (typeof effect !== "undefined" && effect) { effect.viewCount--; }

    readonly property QtObject targetScreen: KWinComponents.SceneView.screen
    readonly property int backgroundMode: effect.configuration.WorkspaceBackground
    // The application grid can have its own solid backdrop (GridBackground), over the wallpaper modes.
    readonly property bool gridSolid: effect.gridMode && effect.configuration.GridBackground === Constants.GridBackground.Solid
    readonly property bool flatBackdrop: gridSolid || backgroundMode === Constants.WorkspaceBackground.Flat
    readonly property string backdropTint: gridSolid ? effect.configuration.GridBackgroundTint
                                                     : effect.configuration.WorkspaceBackgroundTint

    // Space taken by the overview dock on its edge; content areas leave it free.
    readonly property real dockReserve: dockLoader.item ? dockLoader.item.reserve : 0
    readonly property int dockEdge: effect.configuration.DockEdge

    // The mirrored panel (top bar) is also off limits: every content area starts below it and
    // stops above a bottom panel, so strip, boxes, dots, search bar and windows are placed and
    // spaced inside what is left (the grid does the same with its own DockInsets).
    DockInsets {
        id: panelInsets
    }
    readonly property real topReserve: Math.max(dockEdge === Constants.DockEdge.Top ? dockReserve : 0, panelInsets.topInset)
    readonly property real bottomReserve: Math.max(dockEdge === Constants.DockEdge.Bottom ? dockReserve : 0, panelInsets.bottomInset)
    readonly property real leftReserve: Math.max(dockEdge === Constants.DockEdge.Left ? dockReserve : 0, panelInsets.leftInset)
    readonly property real rightReserve: Math.max(dockEdge === Constants.DockEdge.Right ? dockReserve : 0, panelInsets.rightInset)

    // Move to the next (+1) or previous (-1) workspace, wrapping around.
    function switchDesktop(delta) {
        const desktops = KWinComponents.Workspace.desktops;
        const current = desktops.indexOf(KWinComponents.Workspace.currentDesktop);
        if (current < 0 || desktops.length === 0) {
            return;
        }
        KWinComponents.Workspace.currentDesktop = desktops[(current + delta + desktops.length) % desktops.length];
    }

    // The plain wallpaper, always painted while the effect is up. The blurred / tinted backdrop
    // above it fades out when the effect closes; without this layer that fade uncovered the
    // empty black of the effect's own surface (the real desktop is only drawn again once the
    // effect has hidden), a flash of black on every close.
    WorkspaceWallpaper {
        anchors.fill: parent
        desktop: KWinComponents.Workspace.currentDesktop
    }

    // Backdrop: blurred wallpaper, a flat colour, or just a dim layer.
    Item {
        anchors.fill: parent
        // The blurred, dimmed wallpaper around the workspace box stays until the box has all but
        // reached the screen edges (overviewVal is the value the box follows; the last tenth of it
        // is the slow end of the ease), and only then fades: it used to clear long before the
        // zoom was over, so the crisp desktop wallpaper showed around a still zooming box (a
        // wallpaper zooming over the same wallpaper). The same, reversed, on the way in.
        opacity: Math.max(effect.transitions.opacity("backdrop"), Math.min(1, effect.overviewVal * 10))

        Loader {
            id: wallpaperLoader
            anchors.fill: parent
            active: root.backgroundMode === Constants.WorkspaceBackground.Wallpaper && !root.gridSolid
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
                        duration: effect.transitions.switchMs
                        easing.type: Easing.OutCubic
                    }
                }
                FastBlur {
                    anchors.fill: parent
                    source: backgroundItem
                    radius: 64
                    // The blur of a full-screen live copy of the desktop was redone every frame of
                    // the animation; with the desktop visible (no full-screen window hiding it) that
                    // is what made the opening stutter. The wallpaper does not change meanwhile, so
                    // the blurred picture is kept and only redone when the wallpaper changes.
                    cached: true
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: root.flatBackdrop ? Tints.parse(root.backdropTint, Kirigami.Theme.backgroundColor) : Kirigami.Theme.backgroundColor
            opacity: root.flatBackdrop ? 1.0
                : root.backgroundMode === Constants.WorkspaceBackground.Wallpaper ? 0.7 : 0.5
        }

        TapHandler {
            property double pressStamp: 0
            onPressedChanged: if (pressed) { pressStamp = Date.now(); }
            // Closes only on empty space: tiles, cells and dots claim their own taps.
            onTapped: if (effect.claimStamp < pressStamp - 100) { effect.deactivate(); }
        }
    }

    // Everything on top of the backdrop. Fade and Zoom fade it in; Slide also
    // moves it in from the Placement edge. Zoom's window motion comes from
    // WindowHeap through effect.partialActivationFactor.
    Item {
        id: content
        // WindowGrid parents its window thumbnails here (contentItemParent), so they fade, hide
        // and slide with the overview content instead of staying on screen over the grid.
        objectName: "overviewContent"
        width: parent.width
        height: parent.height
        opacity: effect.transitions.opacity("content") * effect.transitions.overviewMix() * effect.transitions.searchOut(root.searchFade)
        visible: effect.transitions.overviewMix() > 0
        transform: TransitionSlide {
            element: "content"
            edge: effect.configuration.Placement
            distance: (effect.configuration.Placement === Constants.Placement.Left
                || effect.configuration.Placement === Constants.Placement.Right ? content.width : content.height) * 0.2
        }

        Loader {
            id: layoutLoader
            anchors.fill: parent
            anchors.topMargin: root.topReserve
            anchors.bottomMargin: root.bottomReserve
            anchors.leftMargin: root.leftReserve
            anchors.rightMargin: root.rightReserve
            focus: !effect.gridMode && !effect.searchView
            // Not built while the grid is fully in: opening straight into the grid must not
            // flash the windows (and their thumbnails) before the grid has finished loading.
            active: !effect.gridMode || effect.gridMix < 1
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

    // The panel above the overview (option PanelInOverview). Overlay and TopBar keep it on screen
    // at full strength for the whole time (per view opacity and transparency, see DockMirror), so
    // it never fades out and pops back at the end of the close. Where the view draws it without
    // its background (OverviewPanelBackground / GridPanelBackground), the second layer below
    // fades that background in and out with the overview, so the panel arrives on the desktop as
    // the real panel looks, with no jump. Hidden draws only that fading layer, like the panel
    // thumbnails in KWin's Window View.
    readonly property bool panelKept: effect.configuration.PanelInOverview !== Constants.PanelInOverview.Hidden
    readonly property int panelBackground: effect.gridMode ? effect.configuration.GridPanelBackground
                                                           : effect.configuration.OverviewPanelBackground
    readonly property bool panelBareHere: panelBackground !== Constants.PanelBackground.Panel
    Loader {
        anchors.fill: parent
        z: 100
        active: root.panelKept
        opacity: (effect.gridMode ? effect.configuration.GridPanelOpacity
                                  : effect.configuration.OverviewPanelOpacity) / 100
        sourceComponent: DockMirror {}
    }
    Loader {
        anchors.fill: parent
        z: 99
        active: (!root.panelKept || root.panelBareHere) && effect.progress < 1
        opacity: 1 - Math.min(1, Math.max(0, effect.progress))
        sourceComponent: DockMirror { forceFull: true }
    }

    // Search view: crossfades over the overview body while a query is typed.
    property real searchFade: effect.searchView ? 1 : 0
    Behavior on searchFade {
        NumberAnimation { duration: effect.transitions.searchFadeMs; easing.type: Easing.OutCubic }
    }
    Loader {
        id: searchLoader
        anchors.fill: parent
        z: 50
        anchors.topMargin: root.topReserve
        anchors.bottomMargin: root.bottomReserve
        anchors.leftMargin: root.leftReserve
        anchors.rightMargin: root.rightReserve
        active: !effect.gridMode && (effect.searchView || root.searchFade > 0)
        focus: effect.searchView
        opacity: effect.transitions.searchIn(root.searchFade) * effect.progress
        source: "SearchView.qml"
    }

    Loader {
        id: gridLoader
        anchors.fill: parent
        anchors.topMargin: root.dockEdge === Constants.DockEdge.Top ? root.dockReserve : 0
        anchors.bottomMargin: root.dockEdge === Constants.DockEdge.Bottom ? root.dockReserve : 0
        anchors.leftMargin: root.dockEdge === Constants.DockEdge.Left ? root.dockReserve : 0
        anchors.rightMargin: root.dockEdge === Constants.DockEdge.Right ? root.dockReserve : 0
        active: effect.gridMode || effect.gridMix > 0
        focus: effect.gridMode
        // GridAnimation: the grid's own entrance (after the overview is gone, see
        // Transitions.gridPhase), FollowStyle hands it back to the transition style.
        readonly property int anim: effect.configuration.GridAnimation
        readonly property bool own: anim !== Constants.GridAnimation.FollowStyle
        // -1 / 0 / 1: direction of the small drift (FadeDown, FadeUp) and of the full slide (SlideDown, SlideUp).
        readonly property int fadeShift: anim === Constants.GridAnimation.FadeDown ? -1
            : anim === Constants.GridAnimation.FadeUp ? 1 : 0
        readonly property int slideShift: anim === Constants.GridAnimation.SlideUp ? 1
            : anim === Constants.GridAnimation.SlideDown ? -1 : 0
        readonly property bool slides: anim === Constants.GridAnimation.SlideUp || anim === Constants.GridAnimation.SlideDown
        readonly property real phase: Math.min(effect.progress, effect.transitions.gridPhase())
        opacity: own ? (slides ? Math.min(1, phase * 4) : phase) : effect.transitions.opacity("grid")
        scale: own ? (anim === Constants.GridAnimation.Scale ? 0.92 + 0.08 * phase : 1) : effect.transitions.scale("grid")
        transform: [
            Translate {
                y: gridLoader.own ? (1 - gridLoader.phase) * (gridLoader.fadeShift * 0.08 + gridLoader.slideShift) * gridLoader.height : 0
            },
            TransitionSlide {
                element: "grid"
                edge: Constants.Placement.Bottom
                distance: gridLoader.own ? 0 : gridLoader.height
            }
        ]
        source: "AppGrid.qml"
    }

    // The overview's own dock (ShowOverviewDock / ShowGridDock per mode), above content and grid.
    Loader {
        id: dockLoader
        z: 90
        active: effect.gridMode ? effect.configuration.ShowGridDock : effect.configuration.ShowOverviewDock
        opacity: effect.transitions.opacity("dock")
        readonly property real slide: effect.transitions.slideAmount("dock", item ? item.thickness : 0)
        x: !item ? 0 : root.dockEdge === Constants.DockEdge.Left ? item.margin - slide
            : root.dockEdge === Constants.DockEdge.Right ? root.width - item.width - item.margin + slide
            : (root.width - item.width) / 2
        y: !item ? 0 : root.dockEdge === Constants.DockEdge.Top ? item.margin - slide
            : root.dockEdge === Constants.DockEdge.Bottom ? root.height - item.height - item.margin + slide
            : (root.height - item.height) / 2
        sourceComponent: OverviewDock { screenWidth: root.width; screenHeight: root.height }
    }

    // One scroll controller for the whole overview, as in GNOME (the pointer can be over the
    // windows, a box, the strip or the dots: it is always the same handler that switches the
    // workspace). The dots only react to clicks. A short lockout after each step keeps one
    // flick or a free-spinning wheel from skipping several workspaces, and a touchpad has to
    // travel a distance before it counts. The app grid and the search view scroll themselves.
    WheelHandler {
        id: wheel
        property real acc: 0
        enabled: !effect.gridMode && !effect.searchView
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const touchpad = event.pixelDelta.x !== 0 || event.pixelDelta.y !== 0;
            const src = touchpad ? event.pixelDelta : event.angleDelta;
            const d = src.y !== 0 ? src.y : src.x;
            if (d === 0 || wheelLimit.running) {
                return;
            }
            const speed = effect.configuration.ScrollSpeed / 100;
            acc += d;
            if (Math.abs(acc) < (touchpad ? 80 / speed : 1)) {
                return;
            }
            // Wheel up / swipe down goes to the previous workspace; ScrollNatural flips it.
            const step = (acc > 0 ? -1 : 1) * (effect.configuration.ScrollNatural ? -1 : 1);
            acc = 0;
            root.switchDesktop(step);
            wheelLimit.interval = 250 / speed;
            wheelLimit.start();
        }
    }
    Timer {
        id: wheelLimit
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
