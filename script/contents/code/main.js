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
