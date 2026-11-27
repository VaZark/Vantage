/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

.pragma library
.import "constants.js" as Constants

// What every Transition style does to each overview element. Pure data and
// maths: Transitions.qml feeds it the effect's progress and the config.
//
//   fade   opacity follows the element's progress
//   slide  element starts displaced by `slide` x the caller's distance, away
//          from its edge, and glides in
//   scale  start scale (1 = no scaling)
//   delay  fraction of the whole transition the element waits before starting
//          (only used when TransitionStagger is on). It still ends with the
//          others, and on close it leaves first, so closing mirrors opening.
//   zoom   (windows only) WindowHeap flies the windows from their real place
//          to the grid, see Transitions.qml windowsZoom
const NONE = {};
const FADE = { fade: true };

function spec(style, element) {
    const T = Constants.Transition;
    switch (style) {
    case T.Gnome:
        switch (element) {
        case "backdrop": return FADE;
        case "windows": return { zoom: true };
        case "strip": return { fade: true, slide: 1 };
        case "dots": return { fade: true, delay: 0.15 };
        case "search": return { fade: true, delay: 0.2 };
        case "dock": return { fade: true, slide: 1, delay: 0.1 };
        case "grid": return { fade: true, slide: 0.08, scale: 0.97 };
        }
        return NONE;
    case T.Cosmic:
        switch (element) {
        case "backdrop": return FADE;
        case "windows": return { fade: true, scale: 0.94 };
        case "strip": return { fade: true, delay: 0.05 };
        case "dots": return { fade: true, delay: 0.1 };
        case "search": return { fade: true, scale: 0.96, delay: 0.1 };
        case "dock": return { fade: true, slide: 0.5, delay: 0.05 };
        case "grid": return { fade: true, scale: 0.94 };
        }
        return NONE;
    case T.Fade:
        return (element === "backdrop" || element === "content" || element === "grid" || element === "dock") ? FADE : NONE;
    case T.Zoom:
        switch (element) {
        case "backdrop": case "content": case "dock": return FADE;
        case "windows": return { zoom: true };
        case "grid": return { fade: true, scale: 0.8 };
        }
        return NONE;
    case T.Slide:
        switch (element) {
        case "backdrop": case "dock": return FADE;
        case "content": return { fade: true, slide: 1 };
        case "grid": return { fade: true, slide: 0.2 };
        }
        return NONE;
    }
    return NONE;
}

function clamp01(v) {
    return Math.max(0, Math.min(1, v));
}

// Progress of one element, 0..1. `progress` may overshoot (OutBack); it is clamped here.
function elementProgress(style, element, progress, stagger) {
    const s = spec(style, element);
    const delay = stagger && s.delay ? s.delay : 0;
    return clamp01((progress - delay) / (1 - delay));
}

function opacity(style, element, progress, stagger) {
    return spec(style, element).fade ? elementProgress(style, element, progress, stagger) : 1;
}

function scale(style, element, progress, stagger) {
    const s = spec(style, element);
    if (s.scale === undefined) {
        return 1;
    }
    return s.scale + (1 - s.scale) * elementProgress(style, element, progress, stagger);
}

// Displacement along the edge axis, in the caller's `distance` units. The
// element starts displaced away from the edge it sits on.
function slideAmount(style, element, progress, stagger, distance) {
    const s = spec(style, element);
    if (!s.slide) {
        return 0;
    }
    return (1 - elementProgress(style, element, progress, stagger)) * s.slide * distance;
}

function offsetX(placement, amount) {
    return placement === Constants.Placement.Left ? -amount : placement === Constants.Placement.Right ? amount : 0;
}

function offsetY(placement, amount) {
    return placement === Constants.Placement.Top ? -amount : placement === Constants.Placement.Bottom ? amount : 0;
}

function easingType(easing, Easing) {
    switch (easing) {
    case Constants.TransitionEasing.OutQuad: return Easing.OutQuad;
    case Constants.TransitionEasing.InOutCubic: return Easing.InOutCubic;
    case Constants.TransitionEasing.OutBack: return Easing.OutBack;
    case Constants.TransitionEasing.Linear: return Easing.Linear;
    }
    return Easing.OutCubic;
}
