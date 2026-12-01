/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kwin as KWinComponents

import "constants.js" as Constants
import "Transitions.js" as Spec

// One instance, `effect.transitions`. Maps the Transition* config keys and the
// effect's progress to per-element animation values so layouts only ask
// "what is my opacity / offset / scale now" and never hardcode an animation.
// What each style does per element: docs/decisions/0019-transitions.md.
QtObject {
    id: tr

    readonly property int style: effect.configuration.Transition
    readonly property bool enabled: style !== Constants.Transition.None && effect.configuration.TransitionMs > 0
    readonly property bool stagger: effect.configuration.TransitionStagger

    // Durations in ms. Zero means "jump".
    readonly property int overviewMs: enabled ? effect.configuration.TransitionMs : 0
    readonly property int appGridOwnMs: effect.configuration.AppGridTransitionMsAuto ? 0 : effect.configuration.AppGridTransitionMs
    readonly property int appGridMs: !enabled ? 0 : appGridOwnMs > 0 ? appGridOwnMs : overviewMs
    readonly property int switchMs: effect.configuration.WorkspaceSwitchTransition === Constants.WorkspaceSwitchTransition.None
        ? 0 : effect.configuration.WorkspaceSwitchMs
    // Cross-fade between the overview and search results (SearchView).
    readonly property int searchFadeMs: Math.round(overviewMs * 0.8)
    // How long the effect must stay visible after a close starts.
    readonly property int closeMs: Math.max(overviewMs, appGridMs)

    readonly property int easing: Spec.easingType(effect.configuration.TransitionEasing, Easing)

    // Per-element values. Names: backdrop, content, windows, strip, dots, search, dock, grid.
    function opacity(element) {
        return Spec.opacity(style, element, progressOf(element), stagger);
    }
    function scale(element) {
        return Spec.scale(style, element, progressOf(element), stagger);
    }
    function offsetX(element, edge, distance) {
        return Spec.offsetX(edge, Spec.slideAmount(style, element, progressOf(element), stagger, distance));
    }
    function offsetY(element, edge, distance) {
        return Spec.offsetY(edge, Spec.slideAmount(style, element, progressOf(element), stagger, distance));
    }
    // Displacement in px of an element that slides in along its edge (dock).
    function slideAmount(element, distance) {
        return Spec.slideAmount(style, element, progressOf(element), stagger, distance);
    }
    // The app grid also depends on how far it is mixed in, so opening the
    // overview straight into the grid fades with the backdrop.
    // Views are shown one after the other, never on top of each other (no ghosting): going
    // overview -> grid the overview fades out during the first half of gridMix and the grid
    // fades in during the second half; the other way round it is mirrored.
    function gridPhase() {
        return Spec.clamp01(effect.gridMix * 2 - 1);
    }
    function progressOf(element) {
        return element === "grid" ? Math.min(effect.progress, gridPhase()) : effect.progress;
    }
    // The overview body: fully gone before the grid starts to appear.
    function overviewMix() {
        return 1 - Spec.clamp01(effect.gridMix * 2);
    }
    // The search view appears after the overview body is gone (and the other way round).
    function searchIn(searchFade) {
        return Spec.clamp01(searchFade * 2 - 1);
    }
    function searchOut(searchFade) {
        return 1 - Spec.clamp01(searchFade * 2);
    }
    // 0..1 for WindowHeap.partialActivationFactor: windows fly from their real place.
    readonly property real windowsZoom: Spec.spec(style, "windows").zoom ? Spec.clamp01(effect.progress) : 1

    // Workspace switch inside the overview. `switchDirection` is +1 when the
    // new workspace is after the old one (wrapping takes the short way), -1
    // before. `switchT` runs 0 -> 1 over switchMs for every change. Incoming
    // content uses switchOffset() / switchOpacity; a carousel can use
    // switchDirection and switchT to move both old and new content.
    property int switchDirection: 1
    property real switchT: 1
    readonly property bool switchVertical: effect.configuration.Layout === Constants.Layout.Side
        || effect.configuration.Placement === Constants.Placement.Left
        || effect.configuration.Placement === Constants.Placement.Right
    readonly property bool switchSlides: effect.configuration.WorkspaceSwitchTransition === Constants.WorkspaceSwitchTransition.Slide
    // Only the Fade mode fades the incoming windows; Slide just scrolls (no fade in).
    readonly property real switchOpacity: switchMs > 0 && !switchSlides ? Spec.clamp01(switchT) : 1
    // Signed displacement in px of the incoming content along the strip axis; `size` is the content's extent.
    function switchOffset(size) {
        return switchSlides && switchMs > 0 ? switchDirection * (1 - switchT) * size * 0.25 : 0;
    }

    readonly property var currentDesktop: KWinComponents.Workspace.currentDesktop
    property int lastIndex: -1
    onCurrentDesktopChanged: {
        const desktops = KWinComponents.Workspace.desktops;
        const index = desktops.indexOf(currentDesktop);
        if (lastIndex >= 0 && index >= 0 && index !== lastIndex) {
            let delta = index - lastIndex;
            if (Math.abs(delta) > desktops.length / 2) {
                delta = -delta;
            }
            switchDirection = delta > 0 ? 1 : -1;
            switchT = 0;
            switchAnimation.restart();
        }
        lastIndex = index;
    }
    Component.onCompleted: lastIndex = KWinComponents.Workspace.desktops.indexOf(currentDesktop)

    property NumberAnimation switchAnimation: NumberAnimation {
        target: tr
        property: "switchT"
        from: 0
        to: 1
        duration: tr.switchMs
        easing.type: tr.easing === Easing.OutBack ? Easing.OutCubic : tr.easing
    }
}
