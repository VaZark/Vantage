/*
    SPDX-License-Identifier: GPL-2.0-or-later

    GNOME-style dash drawn inside the overview, separate from the desktop panel
    (docs/decisions/0014-overview-dock.md). Favourites come from Kicker's
    KAStatsFavoritesModel, running apps from KWin's own window model grouped by
    application, and the menu button opens the application grid.
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents
import org.kde.plasma.plasma5support as Plasma5Support

import "constants.js" as Constants
import "Tints.js" as Tints

Item {
    id: dock

    readonly property int edge: effect.configuration.DockEdge
    readonly property bool vertical: edge === Constants.DockEdge.Left || edge === Constants.DockEdge.Right
    // Size of the output the dock sits on (set by ScreenView); the dock never grows past it.
    property real screenWidth: 0
    property real screenHeight: 0
    readonly property int baseIconSize: Math.max(16, effect.configuration.DockSize)
    // The configured size, shrunk (down to 16 px) until every icon fits along the edge.
    readonly property real fitLength: (vertical ? screenHeight : screenWidth) - margin * 2
    readonly property int fitIconSize: itemCount > 0 && fitLength > 0
        ? Math.floor((fitLength - pad * 2 - Math.max(0, itemCount - 1) * Kirigami.Units.smallSpacing) / itemCount - pad * 2)
        : baseIconSize
    readonly property bool scrolls: effect.configuration.DockOverflow === Constants.DockOverflow.Scroll
    readonly property int iconSize: scrolls ? baseIconSize : Math.max(16, Math.min(baseIconSize, fitIconSize))
    readonly property real pad: Kirigami.Units.smallSpacing * 2
    readonly property real cell: iconSize + pad * 2
    readonly property real margin: Kirigami.Units.largeSpacing * 2
    readonly property real thickness: cell + pad
    // Space the content areas must leave free along the dock's edge.
    readonly property real reserve: thickness + margin * 2

    readonly property bool showFavorites: effect.configuration.ShowFavorites
    readonly property bool showRunning: effect.configuration.OverviewDockShowRunning
    readonly property bool showMenu: effect.configuration.MenuButton

    // Dock entries: { key, name, icon, favRow, window, count }.
    property var entries: []

    // "applications:org.kde.Foo.desktop" or "Foo" -> "org.kde.foo"
    function normalize(id) {
        return String(id).replace(/^applications:/, "").replace(/\.desktop$/, "").toLowerCase();
    }

    function appKey(window) {
        return normalize(window.desktopFileName.length > 0 ? window.desktopFileName : window.resourceClass);
    }

    function rebuild() {
        // Running windows grouped by application, in stacking order of first sight.
        const running = {};
        const order = [];
        for (let i = 0; i < windowItems.count; ++i) {
            const item = windowItems.itemAt(i);
            const w = item ? item.window : null;
            if (!w || w.skipTaskbar || !w.normalWindow) {
                continue;
            }
            const key = appKey(w);
            if (!running[key]) {
                running[key] = { key: key, name: w.caption, icon: w.icon, app: null, window: w, count: 0 };
                order.push(key);
            }
            running[key].count++;
        }
        const list = [];
        if (showFavorites) {
            for (const fav of pinnedApps()) {
                const key = fav.key;
                const run = running[key];
                list.push({ key: key, name: fav.name, icon: fav.icon, app: fav,
                            window: run ? run.window : null, count: run ? run.count : 0 });
                if (run) {
                    run.shown = true; // a running favourite appears once
                }
            }
        }
        if (showRunning) {
            for (const key of order) {
                if (!running[key].shown) {
                    list.push(running[key]);
                }
            }
        }
        const max = effect.configuration.DockMaxIcons;
        entries = max > 0 ? list.slice(0, max) : list;
    }

    function activateWindow(w) {
        if (w.minimized) {
            w.minimized = false;
        }
        if (!w.onAllDesktops && w.desktops.length > 0
                && w.desktops.indexOf(KWinComponents.Workspace.currentDesktop) < 0) {
            KWinComponents.Workspace.currentDesktop = w.desktops[0];
        }
        KWinComponents.Workspace.activeWindow = w;
        effect.deactivate();
    }

    // A launchable app: { key, name, icon, model, row }; trigger() via Kicker's models, as AppGrid does.
    function launch(app) {
        if (app) {
            app.model.trigger(app.row, "", null);
            effect.deactivate();
        }

    }
    // Find an app by desktop id in Kicker's app list.
    function findApp(key) {
        for (let g = 0; g < catalogGroups.count; ++g) {
            const group = catalogGroups.itemAt(g);
            for (let r = 0; group && r < group.apps.count; ++r) {
                const item = group.apps.itemAt(r);
                if (item && item.app.key === key) {
                    return item.app;
                }
            }
        }
        return null;
    }

    // Pinned apps: Kicker's favourites if the user has any there, otherwise the
    // icontasks `launchers` of the user's panel (read once, see the DataSource below).
    // Number of apps in Kicker's catalogue.
    function catalogCount() {
        let n = 0;
        for (let g = 0; g < catalogGroups.count; ++g) {
            const group = catalogGroups.itemAt(g);
            n += group ? group.apps.count : 0;
        }
        return n;
    }

    function pinnedApps() {
        const source = effect.configuration.DockFavoritesSource;
        const out = [];
        for (let r = 0; source !== Constants.DockFavoritesSource.Panel && r < favoriteItems.count; ++r) {
            const item = favoriteItems.itemAt(r);
            if (item) {
                out.push(item.app);
            }
        }
        // Automatic: a "favourites" list holding most of the installed apps is a store that was
        // seeded wrongly (issue #2), not a choice; use the panel's pinned apps instead.
        const all = catalogCount();
        if (source === Constants.DockFavoritesSource.Auto && all >= 10 && out.length > all / 2) {
            out.length = 0;
        }
        if (out.length > 0 || source === Constants.DockFavoritesSource.Favorites) {
            return out;
        }
        for (const id of launcherIds) {
            // preferred://browser is the default web browser: resolve it like Plasma does.
            const raw = id.startsWith("preferred://browser") ? defaultBrowser
                : id.startsWith("preferred:") ? "" : id.replace(/^file:\/\/.*\//, "");
            const app = raw.length > 0 ? findApp(normalize(raw)) : null;
            if (app) {
                out.push(app);
            }
        }
        return out;
    }

    // Drag and drop: an app dropped on the dock from the application grid is pinned; a pinned icon
    // dragged out of the dock is unpinned (the ghost icon follows the pointer).
    property bool dragging: false
    property string dragKey: ""
    property var dragIcon: ""
    function beginIconDrag(entry, scenePos) {
        dragKey = entry.key;
        dragIcon = entry.icon;
        dragging = true;
        moveIconDrag(scenePos);
    }
    function moveIconDrag(scenePos) {
        const p = dock.mapFromItem(null, scenePos.x, scenePos.y);
        dockGhost.x = p.x - dockGhost.width / 2;
        dockGhost.y = p.y - dockGhost.height / 2;
    }
    function endIconDrag(entry, scenePos) {
        const p = dock.mapFromItem(null, scenePos.x, scenePos.y);
        const outside = p.x < 0 || p.y < 0 || p.x > dock.width || p.y > dock.height;
        const app = entry.app ? entry.app : findApp(entry.key);
        if (outside && app && app.fid && effect.favoritesModel.isFavorite(app.fid)) {
            effect.favoritesModel.removeFavorite(app.fid);
        } else if (!outside && entry.app && entry.app.model === effect.favoritesModel) {
            // Dropped inside the dock: a pinned icon moves to the slot under the pointer (the
            // pinned apps come first, in the order of the favourites).
            const slotLength = cell + Kirigami.Units.smallSpacing;
            let slot = Math.floor(((vertical ? p.y : p.x) + dock.scrollOffset - pad) / slotLength);
            let pinned = 0;
            for (const e of entries) {
                if (e.app && e.app.model === effect.favoritesModel) {
                    pinned++;
                }
            }
            slot = Math.max(0, Math.min(pinned - 1, slot));
            const target = entries[slot];
            if (target && target.app && target.app.model === effect.favoritesModel && target.app.row !== entry.app.row
                    && typeof effect.favoritesModel.moveRow === "function") {
                effect.favoritesModel.moveRow(entry.app.row, target.app.row);
            }
        }
        dragging = false;
        dragKey = "";
    }
    Item {
        id: dockGhost
        width: dock.iconSize
        height: width
        z: 50
        visible: dock.dragging
        Kirigami.Icon {
            anchors.fill: parent
            source: dock.dragIcon
            opacity: 0.9
        }
    }
    DropArea {
        id: pinArea
        anchors.fill: parent
        keys: ["vantage-app"]
        enabled: effect.gridMode && dock.showFavorites
        onDropped: drop => {
            const entry = drop.source ? drop.source.entry : null;
            if (entry && entry.fid) {
                effect.favoritesModel.addFavorite(entry.fid);
                drop.source.claimed = true;
            }
            drop.accept();
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: pinArea.containsDrag
        color: "transparent"
        radius: Kirigami.Units.cornerRadius * 2
        border.width: 2
        border.color: Kirigami.Theme.highlightColor
        z: 40
    }

    // Right-click menu of a dock icon: open (a new window when it is running) and pin or unpin.
    // Not `showMenu`: that name is the MenuButton property above, and a second member of the same name
    // shadowed this function, so a right click on a dock icon did nothing.
    function showIconMenu(entry, scenePos) {
        const app = entry.app ? entry.app : findApp(entry.key);
        menuEntry = entry;
        dockMenu.show(dock, scenePos, app ? app.fid : "", entry.count > 0 ? "New window" : "Open");
    }
    property var menuEntry: null
    AppContextMenu {
        id: dockMenu
        onOpenRequested: if (dock.menuEntry) { dock.newInstance(dock.menuEntry); }
    }

    function newInstance(entry) {
        launch(entry.app ? entry.app : findApp(entry.key));
    }

    function primary(entry) {
        if (entry.window) {
            activateWindow(entry.window);
        } else {
            launch(entry.app);
        }
    }

    // Desktop file of the default web browser (for the panel's preferred://browser launcher).
    property string defaultBrowser: ""
    Plasma5Support.DataSource {
        engine: "executable"
        connectedSources: dock.showFavorites ? ["xdg-settings get default-web-browser"] : []
        onNewData: (source, data) => {
            dock.defaultBrowser = String(data.stdout).trim();
            rebuildTimer.restart();
        }
    }

    // plasmashell script that prints the task manager's launchers, then the config file as a fallback.
    readonly property string launchersScript: 'var o="";var ps=panels();'
        + 'for(var i=0;i<ps.length;i++){var ws=ps[i].widgets();'
        + 'for(var j=0;j<ws.length;j++){if(ws[j].type=="org.kde.plasma.icontasks"){'
        + 'ws[j].currentConfigGroup=["General"];o+=ws[j].readConfig("launchers","")+"\\n";}}}print(o)'
    readonly property string launchersCommand:
        "qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '" + launchersScript + "'; "
        + "grep -h '^launchers=' \"$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc\""

    // Read-only look at the panel's pinned launchers (first non-empty `launchers=` line).
    property var launcherIds: []
    Plasma5Support.DataSource {
        engine: "executable"
        // Ask plasmashell for the launchers of the task manager (what the dash panel really
        // holds; the config file lags behind), then fall back to the config file.
        connectedSources: dock.showFavorites
            ? [launchersCommand] : []
        onNewData: (source, data) => {
            const lines = String(data.stdout).split("\n").map(l => l.replace(/^launchers=/, "").trim());
            const first = lines.find(l => l.length > 0);
            dock.launcherIds = first ? first.split(",") : [];
            rebuildTimer.restart();
        }
    }

    // Kicker's favourites and app list, read through their roles by hidden
    // delegates (as AppGrid does; the models' role ids are not reachable from QML).
    Repeater {
        id: favoriteItems
        model: dock.showFavorites ? effect.favoritesModel : null
        onCountChanged: rebuildTimer.restart()
        delegate: Item {
            required property int index
            required property var favoriteId
            required property string display
            required property var decoration
            readonly property var app: ({ key: dock.normalize(favoriteId), fid: String(favoriteId), name: display, icon: decoration,
                                          model: effect.favoritesModel, row: index })
            visible: false
        }
    }
    Repeater {
        id: catalogGroups
        model: dock.showFavorites || dock.showRunning ? effect.appsModel : null
        onCountChanged: rebuildTimer.restart()
        delegate: Item {
            id: group
            required property int index
            required property bool hasChildren
            readonly property alias apps: catalogApps
            visible: false
            Repeater {
                id: catalogApps
                model: group.hasChildren ? effect.appsModel.modelForRow(group.index) : null
                onCountChanged: rebuildTimer.restart()
                delegate: Item {
                    required property int index
                    required property var favoriteId
                    required property string display
                    required property var decoration
                    readonly property var app: ({ key: dock.normalize(favoriteId), fid: String(favoriteId), name: display, icon: decoration,
                                                  model: effect.appsModel.modelForRow(group.index), row: index })
                    visible: false
                }
            }
        }
    }
    Repeater {
        id: windowItems
        model: KWinComponents.WindowFilterModel {
            windowModel: KWinComponents.WindowModel {}
            windowType: KWinComponents.WindowFilterModel.Normal
            minimizedWindows: true
        }
        onCountChanged: rebuildTimer.restart()
        delegate: Item {
            required property KWinComponents.Window window
            visible: false
            Connections {
                target: window
                function onDesktopFileNameChanged() { rebuildTimer.restart(); }
                function onCaptionChanged() { rebuildTimer.restart(); }
            }
        }
    }
    Timer {
        id: rebuildTimer
        interval: 50
        onTriggered: dock.rebuild()
    }
    Component.onCompleted: rebuild()
    onShowFavoritesChanged: rebuildTimer.restart()
    onShowRunningChanged: rebuildTimer.restart()

    // Size to the content; the parent places it on the edge.
    readonly property int itemCount: entries.length + (showMenu ? 1 : 0)
    readonly property real contentLength: itemCount * cell + Math.max(0, itemCount - 1) * Kirigami.Units.smallSpacing + pad * 2
    // Scroll mode: the dock stops at the screen's edge margins and its content slides under the wheel.
    readonly property real length: scrolls && fitLength > 0 ? Math.min(contentLength, fitLength) : contentLength
    readonly property real scrollOffset: vertical ? slider.contentY : slider.contentX
    width: vertical ? thickness : length
    height: vertical ? length : thickness

    function setting(name) {
        const key = (effect.gridMode ? "GridDock" : "OverviewDock") + name;
        // "Follow the theme" is an Automatic switch: -1 (or an empty tint) means the theme decides.
        if (effect.configuration[key + "Auto"]) {
            return name === "Tint" ? "" : -1;
        }
        return effect.configuration[key];
    }

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.cornerRadius * 3
        // Own look per mode (OverviewDock* / GridDock*). -1 follows the theme: theme background at
        // 80 %, 1 px theme-text border at 15 %. DockTint replaces the theme background colour.
        readonly property string tint: dock.setting("Tint")
        readonly property color base: Tints.parse(tint, Kirigami.Theme.backgroundColor)
        readonly property real fill: dock.setting("Opacity")
        readonly property real line: dock.setting("BorderWidth")
        readonly property real lineAlpha: dock.setting("BorderOpacity")
        color: Qt.rgba(base.r, base.g, base.b, fill < 0 ? 0.8 : fill / 100)
        border.width: line < 0 ? 1 : line
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g,
                              Kirigami.Theme.textColor.b, lineAlpha < 0 ? 0.15 : lineAlpha / 100)

        // Swallow clicks so they do not reach the backdrop (which closes the overview).
        MouseArea { anchors.fill: parent }
    }

    Flickable {
        id: slider
        anchors.fill: parent
        clip: dock.scrolls
        interactive: false
        contentWidth: iconGrid.width + (dock.vertical ? 0 : 0)
        contentHeight: iconGrid.height
        boundsBehavior: Flickable.StopAtBounds
        Behavior on contentX { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        Behavior on contentY { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        // Wheel over the dock: one icon per notch along the dock's axis.
        WheelHandler {
            enabled: dock.scrolls && dock.contentLength > dock.length
            onWheel: event => {
                const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                const step = (dock.cell + Kirigami.Units.smallSpacing) * (delta > 0 ? -1 : 1);
                if (dock.vertical) {
                    slider.contentY = Math.max(0, Math.min(slider.contentHeight - slider.height, slider.contentY + step));
                } else {
                    slider.contentX = Math.max(0, Math.min(slider.contentWidth - slider.width, slider.contentX + step));
                }
            }
        }
    Grid {
        id: iconGrid
        x: Math.max(0, (slider.width - width) / 2)
        y: Math.max(0, (slider.height - height) / 2)
        flow: dock.vertical ? Grid.TopToBottom : Grid.LeftToRight
        rows: dock.vertical ? dock.itemCount : 1
        columns: dock.vertical ? 1 : dock.itemCount
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: dock.entries

            delegate: Item {
                id: slot
                required property var modelData
                width: dock.cell
                height: dock.cell

                Rectangle {
                    anchors.fill: parent
                    radius: Kirigami.Units.cornerRadius * 2
                    color: Kirigami.Theme.highlightColor
                    opacity: area.containsMouse ? 0.3 : 0
                }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: dock.iconSize
                    height: dock.iconSize
                    source: slot.modelData.icon
                    opacity: dock.dragKey === slot.modelData.key ? 0.3 : 1
                }
                // Tiny live thumbnail of the app's window (KWin's own WindowThumbnail), on the
                // side of the icon that faces the screen centre. Off by default (DockThumbnails).
                KWinComponents.WindowThumbnail {
                    id: preview
                    readonly property real w: effect.configuration.DockThumbnailSize
                    readonly property real ratio: slot.modelData.window
                        ? Math.max(0.3, slot.modelData.window.height / Math.max(1, slot.modelData.window.width)) : 0.6
                    visible: effect.configuration.DockThumbnails && slot.modelData.window !== null
                    wId: slot.modelData.window ? slot.modelData.window.internalId : ""
                    width: w
                    height: w * ratio
                    x: dock.vertical ? (dock.edge === Constants.DockEdge.Left ? parent.width + Kirigami.Units.smallSpacing
                                                                           : -width - Kirigami.Units.smallSpacing)
                                     : (parent.width - width) / 2
                    y: dock.vertical ? (parent.height - height) / 2
                                     : (dock.edge === Constants.DockEdge.Top ? parent.height + Kirigami.Units.smallSpacing
                                                                           : -height - Kirigami.Units.smallSpacing)
                    z: 5
                }
                // Running indicator, on the dock's side nearest the screen edge.
                Rectangle {
                    visible: slot.modelData.count > 0
                    width: Kirigami.Units.smallSpacing * 1.5
                    height: width
                    radius: width / 2
                    color: Kirigami.Theme.highlightColor
                    x: dock.vertical ? (dock.edge === Constants.DockEdge.Left ? 1 : parent.width - width - 1)
                                     : (parent.width - width) / 2
                    y: dock.vertical ? (parent.height - height) / 2
                                     : (dock.edge === Constants.DockEdge.Top ? 1 : parent.height - height - 1)
                }
                DragHandler {
                    acceptedButtons: Qt.LeftButton
                    target: null
                    onActiveChanged: {
                        if (active) {
                            dock.beginIconDrag(slot.modelData, centroid.scenePosition);
                        } else {
                            dock.endIconDrag(slot.modelData, centroid.scenePosition);
                        }
                    }
                    onCentroidChanged: if (active) { dock.moveIconDrag(centroid.scenePosition); }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            dock.showIconMenu(slot.modelData, area.mapToItem(null, mouse.x, mouse.y));
                        } else if (mouse.button === Qt.MiddleButton) {
                            dock.newInstance(slot.modelData);
                        } else {
                            dock.primary(slot.modelData);
                        }
                    }
                }
            }
        }

        // Menu button, last like GNOME's "Show Apps": toggles the application grid (no on/off indicator).
        Item {
            visible: dock.showMenu
            width: dock.cell
            height: dock.cell

            Rectangle {
                anchors.fill: parent
                radius: Kirigami.Units.cornerRadius * 2
                color: Kirigami.Theme.highlightColor
                opacity: menuArea.containsMouse ? 0.3 : 0
            }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: dock.iconSize
                height: dock.iconSize
                source: "view-app-grid-symbolic"
                fallback: "applications-all"
            }
            MouseArea {
                id: menuArea
                anchors.fill: parent
                hoverEnabled: true
                // A toggle, like GNOME's Show Apps: opens the grid, and from inside the grid goes back.
                onClicked: effect.gridMode ? effect.activate() : effect.openGrid()
            }
        }
    }
    }
}
