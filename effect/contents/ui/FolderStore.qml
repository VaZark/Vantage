/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Application folders, persisted as JSON ({"folders":[{"id","name","apps":[desktop ids]}]}).
// A KWin effect has no file API, so the file is read and written by running `cat` and
// a base64 pipeline through Plasma's "executable" data engine (ADR 0015). One instance
// is shared by every output (created in main.qml).
Item {
    id: store

    // Empty = ~/.config/vantage/app-folders.json (honours XDG_CONFIG_HOME).
    readonly property string customPath: effect.configuration.GridFoldersFile
    readonly property bool active: effect.configuration.GridFolders
    property var folders: []
    // Keys ("app:<id>", "folder:<id>") in the user's own order (set by dragging); unknown keys sort after.
    property var order: []
    property bool loaded: false
    property int serial: 0
    property var pending: ({})

    readonly property string shellPath: customPath.length > 0
        ? "'" + customPath.replace(/'/g, "'\\''") + "'"
        : "\"${XDG_CONFIG_HOME:-$HOME/.config}/vantage/app-folders.json\""

    // Kicker ids look like "applications:org.kde.dolphin.desktop" or a bare desktop id.
    function bare(id) {
        return String(id).replace(/^applications:/, "");
    }

    function same(a, b) {
        return bare(a).toLowerCase() === bare(b).toLowerCase();
    }

    function run(command, callback) {
        const source = command + " # " + (++serial);
        pending[source] = callback;
        executable.connectSource(source);
    }

    function load() {
        run("cat " + shellPath + " 2>/dev/null", out => {
            let parsed = [];
            let parsedOrder = [];
            try {
                const data = JSON.parse(out);
                if (data && Array.isArray(data.order)) {
                    parsedOrder = data.order.map(String);
                }
                if (data && Array.isArray(data.folders)) {
                    parsed = data.folders.filter(f => f && f.id && Array.isArray(f.apps))
                        .map(f => ({ id: String(f.id), name: String(f.name || ""), apps: f.apps.map(String), custom: f.custom === true }));
                }
            } catch (e) {
                // Missing or unreadable file: start without folders.
            }
            folders = parsed;
            order = parsedOrder;
            loaded = true;
        });
    }

    // Write via a temp file and rename, so a crash never leaves half a file.
    function save() {
        const text = JSON.stringify({ folders: folders, order: order }, null, 2) + "\n";
        const b64 = Qt.btoa(text);
        run("f=" + shellPath + "; mkdir -p \"$(dirname \"$f\")\" && echo " + b64
            + " | base64 -d > \"$f.tmp\" && mv \"$f.tmp\" \"$f\"", () => {});
    }

    // The whole visible order, saved as it is after one icon moved.
    function setOrder(keys) {
        order = keys;
        save();
    }

    function commit(next) {
        folders = next;
        save();
    }

    function folderById(id) {
        return folders.find(f => f.id === id) || null;
    }

    function folderOf(appId) {
        return folders.find(f => f.apps.some(a => same(a, appId))) || null;
    }

    function newId() {
        return "f" + Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36);
    }

    // Copy of the list without the app; folders left with fewer than two apps dissolve,
    // except `keep` (a folder about to receive an app).
    function without(list, appId, keep) {
        return list.map(f => Object.assign({}, f, { apps: f.apps.filter(a => !same(a, appId)) }))
                   .filter(f => f.apps.length > 1 || f.id === keep);
    }

    // Drop one app onto another: a new folder holds both. Returns the new folder id.
    function createFolder(appA, appB, name) {
        if (same(appA, appB)) {
            return "";
        }
        const next = without(without(folders, appA, ""), appB, "");
        const folder = { id: newId(), name: name || "Folder", apps: [bare(appB), bare(appA)] };
        next.push(folder);
        commit(next);
        return folder.id;
    }

    function addToFolder(folderId, appId) {
        const target = folderById(folderId);
        if (!target || target.apps.some(a => same(a, appId))) {
            return;
        }
        commit(without(folders, appId, folderId).map(f =>
            f.id === folderId ? Object.assign({}, f, { apps: f.apps.concat([bare(appId)]) }) : f));
    }

    function removeFromFolder(appId) {
        commit(without(folders, appId, ""));
    }

    // Inside a folder the apps are A-Z until one is dragged; from then on the folder keeps its own order.
    function reorderInFolder(folderId, shownApps, appId, targetId, after) {
        const ids = shownApps.map(bare).filter(a => !same(a, appId));
        const at = ids.findIndex(a => same(a, targetId));
        ids.splice(at < 0 ? ids.length : at + (after ? 1 : 0), 0, bare(appId));
        commit(folders.map(f => f.id === folderId ? Object.assign({}, f, { apps: ids, custom: true }) : f));
    }

    function rename(folderId, name) {
        commit(folders.map(f => f.id === folderId ? Object.assign({}, f, { name: name }) : f));
    }

    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            const callback = store.pending[source];
            delete store.pending[source];
            if (callback) {
                callback(String(data["stdout"] || ""));
            }
        }
    }

    onActiveChanged: if (active) { load(); }
    onCustomPathChanged: if (active) { load(); }
    Component.onCompleted: if (active) { load(); }
}
