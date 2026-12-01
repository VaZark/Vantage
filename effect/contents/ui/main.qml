/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Structure adapted from KWin's Cube effect (Vlad Zahorodnii, GPL-2.0-only OR GPL-3.0-only).
*/

import QtQuick
import QtQml
import org.kde.kwin as KWinComponents
import org.kde.plasma.private.kicker as Kicker

import "constants.js" as Constants

KWinComponents.SceneEffect {
    id: effect

    property bool activated: false

    // Number of ScreenViews KWin has created. They exist only while KWin really runs the effect:
    // it refuses to start a second full-screen effect (its own Overview, Grid View, Present
    // Windows) and then `visible` still reads true, so this is the only reliable "is it shown".
    property int viewCount: 0
    // KWin can also stop the effect under us (another full-screen effect takes over). The flags
    // would then say "open" for a screen that shows nothing, and every press would be a no-op.
    onViewCountChanged: {
        if (viewCount === 0 && activated) {
            deactivateTimer.stop();
            visible = false;
            activated = false;
            gridMode = false;
        }
    }
    readonly property int animationDuration: transitions.overviewMs

    // Maps the Transition* config to per-element animation values (opacity, offset, scale).
    readonly property Transitions transitions: Transitions {}

    // 0 -> 1 while the overview opens, 1 -> 0 while it closes. Drives backdrop and chrome.
    property real progress: activated ? 1 : 0
    // Pointer handlers (TapHandler) only take a passive grab, so a tap on a tile or cell
    // also reaches the backdrop below it. Interactive items stamp this on press; the
    // backdrop and the grid ignore a tap whose gesture was stamped (see claimTap()).
    property double claimStamp: 0
    function claimTap() { claimStamp = Date.now(); }
    // One value for everything that moves between "desktop" and "overview": the windows'
    // partialActivationFactor and the growth of the workspace box. KWin's own overview does the
    // same (overviewVal in its Main.qml, animated InOutCubic over the effect's animation time),
    // so wallpaper and windows can never drift apart.
    property real overviewVal: activated ? 1 : 0
    Behavior on overviewVal {
        NumberAnimation { duration: effect.transitions.overviewMs; easing.type: Easing.InOutCubic }
    }
    Behavior on progress {
        NumberAnimation { duration: effect.transitions.overviewMs; easing.type: effect.transitions.easing }
    }

    // 0 = overview body, 1 = application grid. Animates only while the effect is
    // open; opening or closing the effect never replays it (see Transitions.progressOf).
    property real gridMix: gridMode ? 1 : 0
    Behavior on gridMix {
        enabled: effect.activated
        NumberAnimation { duration: effect.transitions.appGridMs; easing.type: effect.transitions.easing }
    }

    // Interface expected by KWin's WindowHeap/WindowHeapDelegate, which look these
    // up on `effect` (in KWin's own Overview they live on the C++ effect).
    // With Zoom the heap interpolates windows from their real place into the grid.
    readonly property real partialActivationFactor: transitions.windowsZoom
    // The drag-out-of-screen signals and checkItem*OutOfScreen() already exist on SceneEffect.
    property bool gestureInProgress: false

    // Shared by every output's search field.
    property string searchText: ""
    // True while the dedicated search view replaces the overview body (SearchMode View).
    readonly property bool searchView: configuration.ShowSearch && searchText.length > 0
        && configuration.SearchMode === Constants.SearchMode.View

    // Application grid state. gridMode shows the grid instead of the overview body.
    property bool gridMode: false
    property string gridText: ""

    // Kicker's models expect a Plasma applet item; a bare item satisfies them.
    Item { id: appletStub }

    // Plasma's own app list (Kicker) and favorites, shared by every output's grid.
    readonly property Kicker.AppsModel appsModel: Kicker.AppsModel {
        autoPopulate: true
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        appletInterface: appletStub
    }
    // Plasma's own favourites store (KActivities stats), under a stable client id of ours. It
    // starts from Plasma's default favourites, is not tied to any panel or launcher instance (so
    // removing a panel cannot lose it) and can be edited with the same model API every launcher
    // uses (addFavorite / removeFavorite).
    readonly property Kicker.KAStatsFavoritesModel favoritesModel: Kicker.KAStatsFavoritesModel {
        enabled: true
        // The client id predates the name Vantage; it stays so the favourites already stored under it survive.
        Component.onCompleted: initForClient("org.kde.gnomify.favorites")
    }

    // Application folders (JSON file, shared by every output's grid).
    readonly property FolderStore folderStore: FolderStore {}

    // Held as a property to keep the component alive and clean it up afterwards.
    property var mainDelegate: Qt.createComponent("ScreenView.qml")
    delegate: mainDelegate

    KWinComponents.ShortcutHandler {
        name: "VantageOverview"
        text: "Show or Hide Overview (Vantage)"
        sequence: "Meta+Shift+G"
        onActivated: effect.toggle()
    }

    // GestureFingers: swipe up opens the overview, then the grid; swipe down steps back. The
    // gesture runs the step once it is recognised (KWin's handler reports progress, but the
    // effect has no way to follow a finger yet: ADR 0033).
    function gestureStep(up) {
        if (up) {
            if (!activated) { activate(); } else if (!gridMode) { openGrid(); }
        } else if (activated) {
            if (gridMode) { activate(); } else { deactivate(); }
        }
    }
    Instantiator {
        // One handler per direction (and per device when the touchscreen is on).
        model: effect.configuration.GestureFingers > 0 ? (effect.configuration.GestureTouchscreen ? 4 : 2) : 0
        delegate: KWinComponents.SwipeGestureHandler {
            required property int index
            direction: index % 2 === 0 ? KWinComponents.SwipeGestureHandler.Up : KWinComponents.SwipeGestureHandler.Down
            deviceType: index < 2 ? KWinComponents.SwipeGestureHandler.Touchpad : KWinComponents.SwipeGestureHandler.Touchscreen
            fingerCount: effect.configuration.GestureFingers
            onActivated: effect.gestureStep(index % 2 === 0)
        }
    }

    // Called by the Vantage Launcher applet when Plasma activates the
    // launcher: panel click, bare Super, Alt+F1 (ADR 0029). State-based instead of timer-based,
    // so a single press never waits.
    KWinComponents.ShortcutHandler {
        name: "VantageLauncherActivate"
        text: "Activate the Vantage overview (launcher)"
        sequence: ""
        onActivated: effect.superPressed()
    }

    // Open-only, so the KWin script can open the overview without ever toggling it shut.
    KWinComponents.ShortcutHandler {
        name: "VantageOverviewOpen"
        text: "Show Overview (Vantage)"
        sequence: ""
        onActivated: effect.activate()
    }

    KWinComponents.ShortcutHandler {
        name: "VantageGrid"
        text: "Show or Hide Application Grid (Vantage)"
        sequence: ""
        onActivated: effect.gridMode && effect.activated ? effect.deactivate() : effect.openGrid()
    }

    // Open-only, so a Super binding or script never toggles the grid shut.
    KWinComponents.ShortcutHandler {
        name: "VantageGridOpen"
        text: "Show Application Grid (Vantage)"
        sequence: ""
        onActivated: effect.openGrid()
    }

    // The effect used to stay up for the whole closing time plus 30 ms, but the picture stops
    // changing well before that (the last part of an ease-in-out is slow): for about the last
    // quarter of the time a finished, still frame sat there and then snapped to the real desktop.
    // Hide it as soon as everything that moves is within a percent or two of its resting value.
    function hideWhenSettled() {
        if (!activated && visible && overviewVal < 0.01 && progress < 0.02 && gridMix < 0.02) {
            deactivateTimer.stop();
            visible = false;
        }
    }
    onOverviewValChanged: hideWhenSettled()
    onProgressChanged: hideWhenSettled()
    onGridMixChanged: hideWhenSettled()

    Timer {
        id: deactivateTimer
        interval: effect.transitions.closeMs + 30
        onTriggered: effect.visible = false
    }

    // One setting per state Vantage is in (Super tap with nothing open / in the overview / in the
    // grid), each choosing the next state, so every flow (overview first, grid first, grid only,
    // overview then grid, grid then overview) is a combination of three choices.
    function superPressed() {
        const c = effect.configuration;
        let next = "";   // "overview", "grid", "close" or "" (nothing)
        if (!activated) {
            next = ["overview", "grid", ""][c.SuperTapAction];
        } else if (gridMode) {
            next = ["close", "overview", ""][c.SuperInGridAction];
        } else {
            next = ["grid", "close", ""][c.SuperDoubleAction];
        }
        if (next === "overview") {
            activate();
        } else if (next === "grid") {
            openGrid();
        } else if (next === "close") {
            deactivate();
        }
    }

    function toggle() {
        if (activated) {
            deactivate();
        } else {
            activate();
        }
    }

    // Show the grid, opening the effect first if needed; works from inside the overview too.
    // Ask KWin to show the effect. True when it did; false when KWin refused (another full-screen
    // effect is running), in which case nothing is left half-open.
    function show() {
        deactivateTimer.stop();
        visible = true;
        if (viewCount === 0) {
            visible = false;
            return false;
        }
        activated = true;
        return true;
    }

    // Show the grid, opening the effect first if needed; works from inside the overview too.
    function openGrid() {
        gridText = "";
        gridMode = true;
        // Reopening during a close reverses the animation from where it is.
        if (!activated && !show()) {
            gridMode = false;
        }
    }

    function activate() {
        gridMode = false;
        if (!activated) {
            show();
        }
    }

    function deactivate() {
        if (!activated) {
            return;
        }
        searchText = "";
        gridText = "";
        // Closing from the grid: hand over to the overview first (gridMix animates while the
        // effect is still activated), so the windows zoom back home under the fading grid
        // instead of the grid fading into an empty surface.
        gridMode = false;
        activated = false;
        deactivateTimer.start();
    }
}
