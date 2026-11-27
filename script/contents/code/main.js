// SPDX-License-Identifier: GPL-2.0-or-later
// Gnomify KWin script: workspace behaviours that need no rendering surface.
// Debug: journalctl --user -b -f | grep -i "gnomify-script:"
"use strict";

function log(message) {
    console.info("gnomify-script: " + message);
}

// Config lives in kwinrc group [Script-gnomify-script]; read on every event so
// changes apply after `qdbus6 org.kde.KWin /KWin reconfigure` without a reload.
function flag(key, fallback) {
    const value = readConfig(key, fallback);
    return value === true || value === "true";
}

// Windows that count as "an app window": ordinary, user-visible, not transient.
function isAppWindow(window) {
    return window !== null && window !== undefined
        && window.normalWindow && !window.transient && !window.skipTaskbar;
}

function appKey(window) {
    const id = window.desktopFileName || window.resourceClass || "";
    return id.toString().toLowerCase();
}

// ---- EmptyWorkspaceOverview -------------------------------------------------
// KWin scripts have no timers, so the debounce is a cooldown: the overview
// shortcut is a toggle and must never fire twice for one burst of closes.
const COOLDOWN_MS = 1000;
let lastTrigger = 0;

function onCurrentDesktop(window) {
    // An empty desktops list means "on all desktops".
    return window.desktops.length === 0 || window.desktops.includes(workspace.currentDesktop);
}

function remainingOnSameScreen(removed) {
    return workspace.windowList().filter(function (window) {
        return window !== removed && isAppWindow(window) && !window.minimized
            && window.output === removed.output && onCurrentDesktop(window);
    });
}

function openOverview() {
    callDBus("org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component",
             "invokeShortcut", "GnomifyOverview");
}

function onWindowRemoved(window) {
    if (!flag("EmptyWorkspaceOverview", true)) {
        return;
    }
    if (!isAppWindow(window) || !onCurrentDesktop(window)) {
        return;
    }
    if (remainingOnSameScreen(window).length > 0) {
        return;
    }
    const now = Date.now();
    if (now - lastTrigger < COOLDOWN_MS) {
        return;
    }
    lastTrigger = now;
    log("last window closed, opening overview");
    openOverview();
}

workspace.windowRemoved.connect(onWindowRemoved);

// ---- OneWindowPerApp --------------------------------------------------------
// Conservative focus-or-raise. The script cannot stop an app from creating a
// window; it only activates the app's existing window so the new one ends up
// behind it. The new window is never closed or moved.
function existingWindowFor(added) {
    const key = appKey(added);
    if (key === "") {
        return null;
    }
    const matches = workspace.windowList().filter(function (window) {
        return window !== added && isAppWindow(window) && appKey(window) === key;
    });
    if (matches.length === 0) {
        return null;
    }
    // Most recently stacked (topmost) match wins.
    const order = workspace.stackingOrder;
    matches.sort(function (a, b) {
        return order.indexOf(b) - order.indexOf(a);
    });
    return matches[0];
}

function onWindowAdded(window) {
    if (!flag("OneWindowPerApp", false) || !isAppWindow(window)) {
        return;
    }
    const existing = existingWindowFor(window);
    if (existing === null) {
        return;
    }
    log("activating existing window of " + appKey(window));
    workspace.activeWindow = existing;
}

workspace.windowAdded.connect(onWindowAdded);
