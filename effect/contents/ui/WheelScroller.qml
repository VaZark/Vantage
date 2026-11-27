/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

// Mouse wheel and touchpad scrolling for a Flickable, with ScrollSpeed and ScrollNatural
// applied. Wheel notches animate smoothly; touchpad pixel deltas move the content directly.
// Also exposes animateTo() for keyboard "keep the selection visible". Place it inside the
// area that should react to the wheel; it fills its parent.
Item {
    id: scroller

    property Flickable flickable
    property bool horizontal: false
    // Pixels per wheel notch at 100 % speed.
    property real notchPx: 90
    readonly property real speed: effect.configuration.ScrollSpeed / 100
    readonly property real direction: effect.configuration.ScrollNatural ? 1 : -1
    readonly property real minPos: flickable ? (horizontal ? flickable.originX : flickable.originY) : 0
    readonly property real maxPos: flickable
        ? minPos + Math.max(0, (horizontal ? flickable.contentWidth - flickable.width
                                           : flickable.contentHeight - flickable.height)) : 0

    // The running animation and where it ends.
    readonly property bool running: anim.running
    readonly property real target: anim.to

    anchors.fill: parent

    function stop() {
        anim.stop();
    }

    function clamp(v) {
        return Math.max(minPos, Math.min(maxPos, v));
    }

    function animateTo(v) {
        if (!flickable) {
            return;
        }
        anim.stop();
        anim.to = clamp(v);
        anim.start();
    }

    function scrollBy(px, smooth) {
        const base = anim.running ? anim.to : (horizontal ? flickable.contentX : flickable.contentY);
        if (smooth) {
            animateTo(base + px);
        } else {
            anim.stop();
            flickable[horizontal ? "contentX" : "contentY"] = clamp(base + px);
        }
    }

    NumberAnimation {
        id: anim
        target: scroller.flickable
        property: scroller.horizontal ? "contentX" : "contentY"
        duration: 160
        easing.type: Easing.OutCubic
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const touchpad = event.pixelDelta.x !== 0 || event.pixelDelta.y !== 0;
            const src = touchpad ? event.pixelDelta : event.angleDelta;
            // Vertical wheel drives horizontal views too.
            const d = scroller.horizontal ? (src.x !== 0 ? src.x : src.y) : (src.y !== 0 ? src.y : src.x);
            if (d === 0) {
                return;
            }
            const px = touchpad ? d : d / 120 * scroller.notchPx;
            scroller.scrollBy(px * scroller.speed * scroller.direction, !touchpad);
        }
    }
}
