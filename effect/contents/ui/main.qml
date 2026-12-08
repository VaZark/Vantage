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

    // Partial drag (ADR 0033): while the fingers are down on a swipe, the values below follow
    // them instead of running their timed animation. dragKind is the step the fingers drive:
    // "open" (desktop -> overview), "close" (overview -> desktop), "grid" (overview -> app grid),
    // "back" (grid -> overview); "" when no swipe is being followed. dragProgress is 0..1 along
    // that step. When the fingers lift, dragKind clears and the values animate on from where
    // they are, to wherever the swipe was committed or cancelled.
    property string dragKind: ""
    property real dragProgress: 0
    readonly property bool dragging: dragKind !== ""
    // 0 = desktop, 1 = overview open (the app grid counts as open).
    readonly property real openness: dragKind === "open" ? dragProgress : dragKind === "close" ? 1 - dragProgress : (activated ? 1 : 0)

    // Number of ScreenViews KWin has created. They exist only while KWin really runs the effect:
    // it refuses to start a second full-screen effect (its own Overview, Grid View, Present
    // Windows) and then `visible` still reads true, so this is the only reliable "is it shown".
    property int viewCount: 0
    // KWin can also stop the effect under us (another full-screen effect takes over). The flags
    // would then say "open" for a screen that shows nothing, and every press would be a no-op.
    onViewCountChanged: {
        if (viewCount === 0 && activated) {
            dragKind = "";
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
    property real progress: openness
    // Pointer handlers (TapHandler) only take a passive grab, so a tap on a tile or cell
    // also reaches the backdrop below it. Interactive items stamp this on press; the
    // backdrop and the grid ignore a tap whose gesture was stamped (see claimTap()).
    property double claimStamp: 0
    function claimTap() { claimStamp = Date.now(); }
    // One value for everything that moves between "desktop" and "overview": the windows'
    // partialActivationFactor and the growth of the workspace box. KWin's own overview does the
    // same (overviewVal in its Main.qml, animated InOutCubic over the effect's animation time),
    // so wallpaper and windows can never drift apart.
    property real overviewVal: openness
    Behavior on overviewVal {
        enabled: !effect.dragging
        NumberAnimation { duration: effect.transitions.overviewMs; easing.type: Easing.InOutCubic }
    }
    Behavior on progress {
        enabled: !effect.dragging
        NumberAnimation { duration: effect.transitions.overviewMs; easing.type: effect.transitions.easing }
    }

    // 0 = overview body, 1 = application grid. Animates only while the effect is
    // open; opening or closing the effect never replays it (see Transitions.progressOf).
    property real gridMix: dragKind === "grid" ? dragProgress : dragKind === "back" ? 1 - dragProgress : (gridMode ? 1 : 0)
    Behavior on gridMix {
        enabled: effect.activated && !effect.dragging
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
    // The dock's pinned apps: our own JSON file, not Plasma's shared favourites (ADR 0039).
    readonly property PinStore pinStore: PinStore {}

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
    // overview follows the fingers (partial drag): `progress` of KWin's handler drives dragKind /
    // dragProgress, and lifting the fingers either commits the step (`activated`) or cancels it.
    function gestureStep(up) {
        if (up) {
            if (!activated) { activate(); } else if (!gridMode) { openGrid(); }
        } else if (activated) {
            if (gridMode) { activate(); } else { deactivate(); }
        }
    }

    // Which step a swipe up/down would drive now, "" when it has none. A swipe that starts while
    // the overview is still closing is not followed (it would jump back to 0): it just opens on release.
    function dragKindFor(up) {
        if (up) {
            return !activated ? (visible ? "" : "open") : (gridMode ? "" : "grid");
        }
        return activated ? (gridMode ? "back" : "close") : "";
    }

    // Index of the handler whose swipe is being followed, -1 when none. KWin also reports
    // `cancelled` on the handler of the opposite direction at the start of every swipe; that one
    // never owns a drag.
    property int dragOwner: -1

    function gestureProgress(index, value) {
        if (dragOwner === -1) {
            const kind = dragKindFor(index % 2 === 0);
            if (value <= 0 || kind === "") {
                return;
            }
            if (kind === "open") {
                deactivateTimer.stop();
                visible = true;
                if (viewCount === 0) {
                    visible = false;   // KWin refused: another full-screen effect is running
                    return;
                }
            } else if (kind === "grid") {
                gridText = "";
            }
            // Zero first: the targets stay where they are when dragKind switches, so nothing animates.
            dragProgress = 0;
            dragKind = kind;
            dragOwner = index;
        } else if (dragOwner !== index) {
            return;
        }
        dragProgress = value;
    }

    // The swipe ended: stop following the fingers (the values animate from here on).
    function gestureEnded() {
        dragKind = "";
        dragOwner = -1;
    }

    // KWin reports a swipe as `activated` only once it is complete (about 27 mm) and as `cancelled`
    // for anything shorter, even 90 % of it. Like GNOME, which snaps to the nearer end, a lift past
    // GestureCommitAt percent counts as finished: the step runs and the values animate on to it.
    function gestureCancelled(index) {
        if (dragOwner !== index) {
            return;
        }
        const commit = dragProgress * 100 >= configuration.GestureCommitAt;
        gestureEnded();
        if (commit) {
            gestureStep(index % 2 === 0);
            return;
        }
        if (!activated) {
            deactivateTimer.start();
            hideWhenSettled();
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
            onProgressChanged: effect.gestureProgress(index, progress)
            onActivated: {
                effect.gestureEnded();
                effect.gestureStep(index % 2 === 0);
            }
            onCancelled: effect.gestureCancelled(index)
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
        if (!activated && !dragging && visible && overviewVal < 0.01 && progress < 0.02 && gridMix < 0.02) {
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
