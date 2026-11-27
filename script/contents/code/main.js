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
// KWin scripts have no timers, so the debounce is a cooldown: it
// stops a burst of closes from calling the open action repeatedly.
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
             "invokeShortcut", "GnomifyOverviewOpen");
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

// ---- WorkspaceWallpaperSync -------------------------------------------------
// Plasma has one wallpaper per activity, not per virtual desktop. With
// WorkspaceWallpaperSync on, the real desktop wallpaper follows the current
// workspace's entry in WorkspaceWallpapers by rewriting the desktop
// containment's wallpaper config through plasmashell's scripting API.
// An empty entry restores the original saved by scripts/workspace-wallpaper.sh
// (WorkspaceWallpaperOriginal = "<plugin>|<image>"). See docs/decisions/0010.
//
// KWin scripts have no timers, so debouncing is single-flight: one request to
// plasmashell at a time; when its reply arrives, the latest wanted wallpaper
// is applied if it changed meanwhile. A burst of switches costs two calls.
const IMAGE_PLUGIN = "org.kde.image";
let wallpaperInFlight = false;
let wallpaperApplied = null;   // last request sent, "<plugin>|<image>"
let wallpaperPending = null;

function configList(key) {
    const value = readConfig(key, []);
    if (Array.isArray(value)) {
        return value.map(String);
    }
    return value === undefined || value === null || value === "" ? [] : String(value).split(",");
}

// "<plugin>|<image>" the real desktop should show for the current workspace, or null.
function wantedWallpaper() {
    const index = workspace.desktops.indexOf(workspace.currentDesktop);
    const entry = (configList("WorkspaceWallpapers")[index] || "").trim();
    if (entry !== "") {
        const url = entry.startsWith("/") ? "file://" + encodeURI(entry) : entry;
        return IMAGE_PLUGIN + "|" + url;
    }
    const original = String(readConfig("WorkspaceWallpaperOriginal", ""));
    return original.indexOf("|") > 0 ? original : null;
}

// Plasma scripting JS run inside plasmashell. Sets the plugin and its Image
// key (switching plugins can leave the old plugin's Image changed, so the
// original is written back too); does nothing when the desktop already matches.
function plasmaScript(wanted) {
    const split = wanted.indexOf("|");
    const plugin = JSON.stringify(wanted.slice(0, split));
    const image = JSON.stringify(wanted.slice(split + 1));
    return "const plugin = " + plugin + "; const image = " + image + ";"
        + "desktops().forEach(function (d) {"
        + "  const group = ['Wallpaper', plugin, 'General'];"
        + "  d.currentConfigGroup = group;"
        + "  const same = d.wallpaperPlugin === plugin"
        + "    && (plugin !== 'org.kde.image' || d.readConfig('Image') === image);"
        + "  if (same) { return; }"
        + "  d.wallpaperPlugin = plugin;"
        + "  d.currentConfigGroup = group;"
        + "  if (image !== '') {"
        + "    d.writeConfig('Image', image);"
        + "    d.reloadConfig();"
        + "  }"
        + "});";
}

function syncWallpaper() {
    if (!flag("WorkspaceWallpaperSync", false)) {
        wallpaperApplied = null;   // re-evaluate from scratch when switched on again
        return;
    }
    const wanted = wantedWallpaper();
    if (wanted === null || wanted === wallpaperApplied) {
        return;
    }
    if (wallpaperInFlight) {
        wallpaperPending = true;
        return;
    }
    wallpaperInFlight = true;
    wallpaperApplied = wanted;
    log("applying workspace wallpaper " + wanted.slice(wanted.indexOf("|") + 1));
    callDBus("org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell", "evaluateScript",
             plasmaScript(wanted), function () {
        wallpaperInFlight = false;
        if (wallpaperPending) {
            wallpaperPending = false;
            syncWallpaper();
        }
    });
}

workspace.currentDesktopChanged.connect(syncWallpaper);

// ---- DynamicWorkspaces -------------------------------------------------------
// GNOME-style dynamic workspaces: keep exactly one empty workspace at the end and remove the
// other empty ones. Fixed (the default) leaves KWin's own desktop count alone. Windows that are
// on all desktops do not make a workspace non-empty. The current workspace is never removed, so
// the one you just left disappears on the next change. createDesktop/removeDesktop raise
// desktopsChanged, hence the re-entrancy guard.
let dynamicBusy = false;

function desktopHasWindow(desktop) {
    return workspace.windowList().some(function (window) {
        return isAppWindow(window) && window.desktops.length > 0 && window.desktops.includes(desktop);
    });
}

function ensureDynamicWorkspaces() {
    if (dynamicBusy || !flag("DynamicWorkspaces", false)) {
        return;
    }
    dynamicBusy = true;
    try {
        // Drop empty workspaces except the current one and the last.
        let list = workspace.desktops.slice();
        for (let i = list.length - 2; i >= 0; --i) {
            if (list[i] !== workspace.currentDesktop && !desktopHasWindow(list[i])) {
                log("removing empty workspace " + (i + 1));
                workspace.removeDesktop(list[i]);
            }
        }
        // Collapse extra empty workspaces at the end into one.
        list = workspace.desktops.slice();
        while (list.length > 1 && !desktopHasWindow(list[list.length - 1])
               && !desktopHasWindow(list[list.length - 2])
               && list[list.length - 1] !== workspace.currentDesktop) {
            log("removing extra empty workspace at the end");
            workspace.removeDesktop(list[list.length - 1]);
            list = workspace.desktops.slice();
        }
        // The last workspace holds a window: add the empty one after it.
        list = workspace.desktops.slice();
        if (desktopHasWindow(list[list.length - 1])) {
            log("adding an empty workspace at the end");
            workspace.createDesktop(list.length, "Desktop " + (list.length + 1));
        }
    } finally {
        dynamicBusy = false;
    }
}

function watchWindowDesktops(window) {
    if (window && window.desktopsChanged) {
        window.desktopsChanged.connect(ensureDynamicWorkspaces);
    }
}

workspace.windowList().forEach(watchWindowDesktops);
workspace.windowAdded.connect(function (window) {
    watchWindowDesktops(window);
    ensureDynamicWorkspaces();
});
workspace.windowRemoved.connect(ensureDynamicWorkspaces);
workspace.currentDesktopChanged.connect(ensureDynamicWorkspaces);
if (workspace.desktopsChanged) {
    workspace.desktopsChanged.connect(ensureDynamicWorkspaces);
}
ensureDynamicWorkspaces();
