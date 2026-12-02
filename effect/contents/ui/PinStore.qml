/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.plasma.plasma5support as P5Support

import "Pins.js" as Pins

// The apps pinned to the dock, persisted as JSON ({"pins":["org.kde.dolphin.desktop", ...]}) in
// the order the dock shows them (docs/decisions/0039-own-pin-store.md). Plasma's own favourites
// (KActivities) are shared by every launcher, which relinked apps the user had unpinned here.
// File access works as in FolderStore: the `executable` data engine runs `cat` and a base64 write.
// One instance is shared by every output (created in main.qml). Same function names as Kicker's
// favourites model, so the call sites read the same.
Item {
    id: store

    // Empty = ~/.config/vantage/dock-pins.json (honours XDG_CONFIG_HOME).
    readonly property string customPath: effect.configuration.DockPinsFile
    // Desktop ids without the "applications:" prefix, in dock order.
    property var pins: []
    // False until a file was read; true when it exists, even with an empty list (the user unpinned
    // everything), so the dock does not fall back to the panel's launchers behind their back.
    property bool hasFile: false
    // What the dock shows while there is no file (the panel's launchers); the first change starts
    // from it, so pinning one app does not make the others vanish.
    property var shown: []
    property int serial: 0
    property var pending: ({})

    readonly property string shellPath: customPath.length > 0
        ? "'" + customPath.replace(/'/g, "'\\''") + "'"
        : "\"${XDG_CONFIG_HOME:-$HOME/.config}/vantage/dock-pins.json\""

    function bare(id) {
        return Pins.bare(id);
    }

    // The list a change starts from: the saved pins, or what the dock shows until there is a file.
    function current() {
        return hasFile ? pins : shown;
    }

    function isFavorite(id) {
        return Pins.indexOf(current(), id) >= 0;
    }

    function addFavorite(id) {
        commit(Pins.added(current(), id));
    }

    function removeFavorite(id) {
        commit(Pins.removed(current(), id));
    }

    function moveRow(from, to) {
        commit(Pins.moved(current(), from, to));
    }

    function commit(next) {
        pins = next;
        hasFile = true;
        // Write via a temp file and rename, so a crash never leaves half a file.
        const b64 = Qt.btoa(JSON.stringify({ pins: pins }, null, 2) + "\n");
        run("f=" + shellPath + "; mkdir -p \"$(dirname \"$f\")\" && echo " + b64
            + " | base64 -d > \"$f.tmp\" && mv \"$f.tmp\" \"$f\"", () => {});
    }

    function run(command, callback) {
        const source = command + " # " + (++serial);
        pending[source] = callback;
        executable.connectSource(source);
    }

    function load() {
        run("cat " + shellPath + " 2>/dev/null", out => {
            try {
                const data = JSON.parse(out);
                if (data && Array.isArray(data.pins)) {
                    pins = data.pins.map(p => bare(p));
                    hasFile = true;
                }
            } catch (e) {
                // Missing or unreadable file: the dock falls back to the panel's launchers.
            }
        });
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

    onCustomPathChanged: load()
    Component.onCompleted: load()
}
