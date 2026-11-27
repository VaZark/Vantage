/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

import "constants.js" as Constants

// GNOME-style application grid for one output. The app list, ordering and launch
// come from Plasma's own Kicker AppsModel (shared, created in main.qml); this item
// only filters, orders favorites first and lays the entries out.
FocusScope {
    id: grid

    readonly property var appsModel: effect.appsModel
    // GridColumns 0 = auto: as many cells of the target width as fit the body.
    readonly property bool autoColumns: effect.configuration.GridColumns === 0
    readonly property int columns: autoColumns
        ? Math.max(2, Math.min(16, Math.floor(bodyW / (screenScale * effect.configuration.GridIconSize * 2.4))))
        : Math.max(2, effect.configuration.GridColumns)
    readonly property real screenScale: Math.max(0.75, Math.min(2, height / 1080))
    readonly property bool favoritesFirst: effect.configuration.GridShowFavoritesFirst
    readonly property bool paged: effect.configuration.GridMode === Constants.GridMode.Pages
    // Vertical: scroll down / stacked pages. Horizontal: scroll sideways / side-by-side pages.
    // Auto (default): vertical for Scroll, horizontal for Pages, as in GNOME.
    readonly property bool vertical: effect.configuration.GridOrientation === Constants.GridOrientation.Auto
        ? !paged
        : effect.configuration.GridOrientation === Constants.GridOrientation.Vertical
    // Rows are bounded (by the body height) in pages and in horizontal scroll; vertical scroll is endless.
    readonly property bool boundedRows: paged || !vertical
    property var entries: []
    property int current: 0
    // Every installed app by lower-case desktop id (folders resolve their members here).
    property var appMap: ({})
    readonly property alias folderLayer: folderLayer
    readonly property alias gridBody: body
    readonly property var folderStore: effect.folderStore

    // Geometry shared by both modes. The content area excludes panels (DockInsets);
    // the icon scales with screen height and shrinks to fit narrow screens.
    readonly property real areaX: insets.leftInset
    readonly property real areaY: insets.topInset
    readonly property real areaW: width - insets.leftInset - insets.rightInset
    readonly property real areaH: height - insets.topInset - insets.bottomInset
    readonly property real sideMargin: Math.max(Kirigami.Units.gridUnit * 2, areaW * 0.05)
    readonly property real bodyW: areaW - 2 * sideMargin
    readonly property real bodyTop: areaY + field.y + field.height + Kirigami.Units.gridUnit * 1.5
    readonly property real bodyBottom: areaY + areaH - Kirigami.Units.gridUnit
    // Horizontal pages keep a dots row below the body; vertical pages put the dots in the side margin.
    readonly property real bodyH: bodyBottom - bodyTop - (paged && !vertical ? dotsHeight : 0)
    readonly property real dotsHeight: Kirigami.Units.gridUnit * 2
    readonly property real labelHeight: labelMetrics.height * 2
    readonly property real cellOverhead: labelHeight + Kirigami.Units.smallSpacing
                                         + 2 * (Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing / 2)
    readonly property real baseIcon: Math.min(
        effect.configuration.GridIconSize * screenScale,
        bodyW / columns / 1.4)
    readonly property bool fixedRows: boundedRows && effect.configuration.GridRows > 0
    // The tile (icon + label) has a fixed size; what is left over is gap between tiles.
    // GridRowGap / GridColumnGap 0 = spread the leftover evenly; otherwise a fixed gap (px at 1080p).
    readonly property real rowGap: effect.configuration.GridRowGap * screenScale
    readonly property real columnGap: effect.configuration.GridColumnGap * screenScale
    readonly property real tightW: Math.min(iconPx * 1.9, bodyW / columns)
    readonly property real tightH: iconPx + cellOverhead
    readonly property int rows: !boundedRows ? 0 : fixedRows ? effect.configuration.GridRows
                                : Math.max(1, Math.floor(bodyH / (baseIcon + cellOverhead + rowGap)))
    readonly property real cellH: !boundedRows ? baseIcon + cellOverhead + (rowGap > 0 ? rowGap : 0)
                                : rowGap > 0 ? tightH + rowGap : bodyH / rows
    readonly property real iconPx: fixedRows ? Math.max(16, Math.min(baseIcon, bodyH / rows - rowGap - cellOverhead)) : baseIcon
    // Auto columns share the whole body width evenly; fixed columns cap the cell width.
    readonly property real cellW: columnGap > 0 ? tightW + columnGap : bodyW / columns

    FontMetrics {
        id: labelMetrics
        font: Kirigami.Theme.defaultFont
    }
    DockInsets {
        id: insets
    }

    // Rebuild the visible list: filter by name or description, favorites first, else A-Z.
    // Kicker's model is grouped by category, so walk groups, then apps.
    function rebuild(keepCurrent) {
        const query = effect.gridText.trim().toLowerCase();
        const favs = [];
        for (let i = 0; i < favoriteItems.count; ++i) {
            const fav = favoriteItems.itemAt(i);
            if (fav) {
                favs.push(String(fav.favoriteId).toLowerCase());
            }
        }
        const seen = {};
        const list = [];
        const all = {};
        // Folders only show in the unfiltered grid; search results are flat.
        const useFolders = folderStore.active && query.length === 0;
        for (let g = 0; g < groups.count; ++g) {
            const group = groups.itemAt(g);
            if (!group) {
                continue;
            }
            for (let r = 0; r < group.apps.count; ++r) {
                const item = group.apps.itemAt(r);
                if (!item || item.hasChildren || seen[item.favoriteId]) {
                    continue;
                }
                seen[item.favoriteId] = true;
                const bare = folderStore.bare(item.favoriteId).toLowerCase();
                all[bare] = { kind: "app", key: "app:" + bare, id: bare, group: g, row: r, name: item.name, icon: item.icon };
                if (useFolders && folderStore.folderOf(bare)) {
                    continue;
                }
                if (query.length > 0 && item.name.toLowerCase().indexOf(query) < 0
                        && item.description.toLowerCase().indexOf(query) < 0) {
                    continue;
                }
                const fav = favoritesFirst ? favs.indexOf(String(item.favoriteId).toLowerCase()) : -1;
                list.push({ kind: "app", key: "app:" + bare, id: bare, group: g, row: r, name: item.name, icon: item.icon, fav: fav });
            }
        }
        appMap = all;
        if (useFolders) {
            for (const f of folderStore.folders) {
                const icons = f.apps.map(a => all[folderStore.bare(a).toLowerCase()]).filter(e => !!e).map(e => e.icon);
                if (icons.length > 0) {
                    list.push({ kind: "folder", key: "folder:" + f.id, folderId: f.id, name: f.name, icons: icons, fav: -1 });
                }
            }
        }
        list.sort((a, b) => {
            if ((a.fav >= 0) !== (b.fav >= 0)) {
                return a.fav >= 0 ? -1 : 1;
            }
            if (a.fav >= 0 && a.fav !== b.fav) {
                return a.fav - b.fav;
            }
            return a.name.localeCompare(b.name);
        });
        entries = list;
        current = keepCurrent ? Math.min(current, Math.max(0, list.length - 1)) : 0;
    }

    function launch(index) {
        if (index < 0 || index >= entries.length) {
            return;
        }
        const entry = entries[index];
        if (entry.kind === "folder") {
            folderLayer.openFolder(entry.folderId);
            return;
        }
        launchApp(entry);
    }

    function launchApp(entry) {
        appsModel.modelForRow(entry.group).trigger(entry.row, "", null);
        effect.deactivate();
    }

    Component.onCompleted: {
        rebuild();
        field.forceActiveFocus();
    }
    Connections {
        target: effect
        function onGridTextChanged() { folderLayer.close(); grid.rebuild(); }
    }
    Connections {
        target: grid.folderStore
        function onFoldersChanged() { grid.rebuild(true); }
    }

    // Favorites in Plasma's order; the model's own `favorites` list is deprecated and empty.
    Repeater {
        id: favoriteItems
        model: effect.favoritesModel
        onCountChanged: rebuildTimer.restart()
        delegate: Item {
            required property var favoriteId
            visible: false
        }
    }

    // Reads the model through its role names; one cheap object per app.
    Repeater {
        id: groups
        model: grid.appsModel
        onCountChanged: rebuildTimer.restart()
        delegate: Item {
            id: group
            required property int index
            required property bool hasChildren
            readonly property alias apps: appsRepeater
            visible: false
            Repeater {
                id: appsRepeater
                model: group.hasChildren ? grid.appsModel.modelForRow(group.index) : null
                onCountChanged: rebuildTimer.restart()
                delegate: Item {
                    required property string display
                    required property var decoration
                    required property string description
                    required property var favoriteId
                    required property bool hasChildren
                    readonly property string name: display
                    readonly property var icon: decoration
                    visible: false
                }
            }
        }
    }
    Timer {
        id: rebuildTimer
        interval: 50
        onTriggered: grid.rebuild()
    }

    function move(delta) {
        current = Math.max(0, Math.min(entries.length - 1, current + delta));
    }

    // Arrow/page keys from the search field. Returns true when handled.
    function navigate(key) {
        if (folderLayer.isOpen) {
            return folderLayer.navigate(key);
        }
        if (body.item && body.item.navigate(key)) {
            return true;
        }
        switch (key) {
        case Qt.Key_Home: current = 0; return true;
        case Qt.Key_End: current = Math.max(0, entries.length - 1); return true;
        case Qt.Key_Left: move(-1); return true;
        case Qt.Key_Right: move(1); return true;
        case Qt.Key_Up: move(-columns); return true;
        case Qt.Key_Down: move(columns); return true;
        }
        return false;
    }

    PlasmaExtras.SearchField {
        id: field
        y: Kirigami.Units.gridUnit * 2
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 20)
        focus: true
        text: effect.gridText
        onTextChanged: effect.gridText = text

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Return:
            case Qt.Key_Enter:
                if (folderLayer.isOpen) { folderLayer.activate(); } else { grid.launch(grid.current); }
                break;
            case Qt.Key_Left:
                if (text.length && field.cursorPosition !== 0) { return; }
                grid.navigate(event.key);
                break;
            case Qt.Key_Right:
                if (text.length && field.cursorPosition !== text.length) { return; }
                grid.navigate(event.key);
                break;
            case Qt.Key_Up:
            case Qt.Key_Down:
            case Qt.Key_PageUp:
            case Qt.Key_PageDown:
                grid.navigate(event.key);
                break;
            case Qt.Key_Home:
            case Qt.Key_End:
                // Home/End edit the text once something is typed.
                if (text.length) { return; }
                grid.navigate(event.key);
                break;
            default:
                return;
            }
            event.accepted = true;
        }
    }

    // Esc closes an open folder first, then (unhandled here) the grid.
    Keys.onEscapePressed: event => {
        event.accepted = folderLayer.isOpen;
        folderLayer.close();
    }

    // Click on empty space closes, like the overview backdrop (the grid view sits above it).
    TapHandler {
        // Taps on a cell (stamped by AppCell) are not "empty space".
        enabled: !folderLayer.isOpen
        property double pressStamp: 0
        onPressedChanged: if (pressed) { pressStamp = Date.now(); }
        // A cell stamps on press as well; a cell stamp from this gesture means it is not empty space.
        onTapped: if (effect.claimStamp < pressStamp - 100) { effect.deactivate(); }
    }

    Loader {
        id: body
        x: grid.areaX + grid.sideMargin
        y: grid.bodyTop
        width: grid.bodyW
        height: grid.bodyBottom - grid.bodyTop
        sourceComponent: grid.paged ? pagedComponent : scrollComponent
    }

    Component {
        id: pagedComponent
        PagedGrid {
            host: grid
        }
    }

    Component {
        id: scrollComponent
        ScrollGrid {
            host: grid
        }
    }

    FolderLayer {
        id: folderLayer
        host: grid
    }
}
