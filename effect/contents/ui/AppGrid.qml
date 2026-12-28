/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents
import org.kde.plasma.extras as PlasmaExtras

import "constants.js" as Constants
import "Pins.js" as Pins

// GNOME-style application grid for one output. The app list, ordering and launch
// come from Plasma's own Kicker AppsModel (shared, created in main.qml); this item
// only filters, orders favorites first and lays the entries out.
FocusScope {
    id: grid

    readonly property var appsModel: effect.appsModel
    // GridScaleBasis Physical: the grid is sized for the real screen, so icons keep about the same
    // physical size on a 14" laptop and a 32" monitor (96 px at 96 dpi). Qt's pixelDensity comes
    // from the display's reported size (px per mm of the panel) and is divided by the output
    // scale to get logical pixels. Resolution: scale with screen height, 1080p = 1.
    readonly property real physicalScale: Screen.pixelDensity > 0
        ? Screen.pixelDensity / Math.max(1, Screen.devicePixelRatio) / (96 / 25.4) : height / 1080
    readonly property real screenScale: Math.max(0.75, Math.min(2,
        effect.configuration.GridScaleBasis === Constants.GridScaleBasis.Physical ? physicalScale : height / 1080))
    readonly property bool favoritesFirst: effect.configuration.GridShowFavoritesFirst
    readonly property bool paged: effect.configuration.GridMode === Constants.GridMode.Pages
    // Vertical: scroll down / stacked pages. Horizontal: scroll sideways / side-by-side pages.
    // Auto (default): vertical for Scroll, horizontal for Pages, as in GNOME.
    readonly property bool vertical: effect.configuration.GridOrientation === Constants.GridOrientation.Auto
        ? !paged
        : effect.configuration.GridOrientation === Constants.GridOrientation.Vertical
    // Rows are bounded (by the body height) in pages and in horizontal scroll; vertical scroll is endless.
    readonly property bool boundedRows: paged || !vertical
    // The top level (apps and folders); `entries` is what is on screen.
    property var gridEntries: []
    readonly property var entries: folderLayer.isOpen ? folderLayer.items : gridEntries
    readonly property bool inFolder: folderLayer.isOpen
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
    // Search field, applications and the optional thumbnails (GridShowWorkspaces), stacked from the
    // top as GridStack orders and spaces them; the applications take what the other two leave.
    readonly property bool stripOn: effect.configuration.GridShowWorkspaces && gridStrip.thickness > 0
    readonly property var spec: Constants.gridStack(effect.configuration)
    readonly property var order: spec.order
    readonly property real edgeGap: Kirigami.Units.gridUnit * 0.5
    readonly property real fieldPad: Kirigami.Units.gridUnit * 1.5
    readonly property bool searchShown: effect.configuration.GridShowSearch
    readonly property var sizes: [searchShown ? field.height + 2 * fieldPad : 0, 0, stripOn ? gridStrip.thickness + edgeGap : 0]
    readonly property var rects: Constants.stack(true, order, sizes, Constants.GridElement.Apps, areaW, areaH, spec.margins)
    readonly property rect appsRect: Qt.rect(areaX, areaY + rects[Constants.GridElement.Apps].y,
                                             areaW, rects[Constants.GridElement.Apps].height)
    // Nothing above the applications: keep the gap the search field's padding would otherwise give.
    readonly property bool appsFirst: order.slice(0, order.indexOf(Constants.GridElement.Apps)).every(id => sizes[id] === 0)
    readonly property real sideMargin: effect.configuration.GridPadding > 0 ? effect.configuration.GridPadding * screenScale
                                                                       : Math.max(Kirigami.Units.gridUnit * 2, areaW * 0.05)
    readonly property real bodyW: areaW - 2 * sideMargin
    readonly property real appsTop: appsRect.y + (appsFirst ? fieldPad : 0)
    // An open folder puts its header above the icons.
    readonly property real bodyTop: appsTop + (inFolder ? folderHeader.height : 0)
    readonly property real bodyBottom: appsRect.y + appsRect.height - Kirigami.Units.gridUnit
    // Horizontal pages keep a dots row below the body; vertical pages put the dots in the side margin.
    readonly property real bodyH: bodyBottom - bodyTop - (paged && !vertical ? dotsHeight : 0)
    readonly property real dotsHeight: Kirigami.Units.gridUnit * 2
    readonly property real labelHeight: labelMetrics.height * effect.configuration.GridLabelSize / 100
    // Label spacing for every cell, app or folder: space between icon and name, and padding inside the tile.
    readonly property real labelGap: effect.configuration.GridLabelGap * screenScale
    readonly property real tilePadding: effect.configuration.GridTilePadding * screenScale
    readonly property real cellOverhead: labelHeight + labelGap + 2 * (tilePadding + Kirigami.Units.smallSpacing / 2)
    // Auto-fit, like CSS grid `repeat(auto-fit, minmax(tile, 1fr))` with a minimum track count:
    // the icon size is the configured one; as many columns and rows as fit are used, never
    // fewer than the minimum (4 columns x 3 rows on the horizontal axis, 3 x 4 on the vertical
    // one). Only when even the minimum does not fit does the icon shrink. Changing the icon size
    // reflows the grid. GridColumns / GridRows > 0 pin the count instead of fitting it.
    // GridColumns / GridRows when pinned (Auto off), else 0 = fit.
    readonly property int pinnedColumns: effect.configuration.GridColumnsAuto ? 0 : effect.configuration.GridColumns
    readonly property int pinnedRows: effect.configuration.GridRowsAuto ? 0 : effect.configuration.GridRows
    readonly property int minColumns: pinnedColumns > 0 ? pinnedColumns
        : Math.max(1, vertical ? effect.configuration.GridMinRows : effect.configuration.GridMinColumns)
    readonly property int minRows: pinnedRows > 0 ? pinnedRows
        : Math.max(1, vertical ? effect.configuration.GridMinColumns : effect.configuration.GridMinRows)
    // Gaps: GridRowGap / GridColumnGap > 0 fix them, 0 = at least this much
    // (relative to the icon) and the leftover space is spread evenly.
    readonly property real autoColGap: 0.75
    readonly property real autoRowGap: 0.1
    readonly property real rowGap: (effect.configuration.GridRowGapAuto ? 0 : effect.configuration.GridRowGap) * screenScale
    readonly property real columnGap: (effect.configuration.GridColumnGapAuto ? 0 : effect.configuration.GridColumnGap) * screenScale
    readonly property real baseIcon: effect.configuration.GridIconSizeAuto
        ? Constants.GridIconDesign * Constants.autoIconScale(screenScale)
        : effect.configuration.GridIconSize * screenScale
    readonly property real iconCapW: columnGap > 0
        ? (bodyW + columnGap) / minColumns - columnGap - cellOverhead
        : (bodyW - minColumns * cellOverhead) / (minColumns * (1 + autoColGap) - autoColGap)
    readonly property real iconCapH: !boundedRows ? baseIcon : rowGap > 0
        ? (bodyH + rowGap) / minRows - rowGap - cellOverhead
        : (bodyH - minRows * cellOverhead) / (minRows * (1 + autoRowGap) - autoRowGap)
    readonly property real iconPx: Math.max(16, Math.min(baseIcon, iconCapW, iconCapH))
    // One square template for every tile (app, folder, folder content): padding, icon, gap, one name
    // line, padding. A long name is shown in full by growing the tile on hover (AppCell).
    readonly property real tightH: iconPx + cellOverhead
    readonly property real tightW: tightH
    readonly property real minColGap: columnGap > 0 ? columnGap : iconPx * autoColGap
    readonly property real minRowGap: rowGap > 0 ? rowGap : iconPx * autoRowGap
    readonly property int columns: pinnedColumns > 0
        ? Math.max(2, pinnedColumns)
        : Math.max(minColumns, Math.floor((bodyW + minColGap) / (tightW + minColGap)))
    readonly property int rows: !boundedRows ? 0 : pinnedRows > 0
        ? pinnedRows
        : Math.max(minRows, Math.floor((bodyH + minRowGap) / (tightH + minRowGap)))
    // Slot sizes: fixed gap, or the free space shared evenly between the tracks.
    // A result list shorter than one row (search) is centred on the first row, or starts at the
    // grid's start edge (GridSearchAlign); a full grid is unaffected.
    readonly property int shownColumns: effect.configuration.GridSearchAlign === Constants.GridSearchAlign.Center
        ? Math.max(1, Math.min(columns, entries.length)) : columns
    readonly property real cellW: columnGap > 0 ? tightW + columnGap : bodyW / columns
    readonly property real cellH: !boundedRows ? tightH + minRowGap
                                : rowGap > 0 ? tightH + rowGap : bodyH / rows

    FontMetrics {
        id: labelMetrics
        font: Kirigami.Theme.defaultFont
    }
    DockInsets {
        id: insets
    }

    readonly property bool hidePinned: Pins.hiddenFromGrid(effect.configuration, effect.gridText)
    onHidePinnedChanged: rebuildTimer.restart()

    // Rebuild the visible list: filter by name or description, favorites first, else A-Z.
    // Kicker's model is grouped by category, so walk groups, then apps.
    function rebuild(keepCurrent) {
        const query = effect.gridText.trim().toLowerCase();
        const favs = [];
        for (const pin of effect.pinStore.current()) {
            favs.push(pin.toLowerCase());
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
                // Left out of `all` too, so a folder does not list it either.
                if (hidePinned && favs.indexOf(folderStore.bare(item.favoriteId).toLowerCase()) >= 0) {
                    continue;
                }
                const bare = folderStore.bare(item.favoriteId).toLowerCase();
                all[bare] = {
                    kind: "app", key: "app:" + bare, id: bare, fid: String(item.favoriteId),
                    group: g, row: r, name: item.name, icon: item.icon
                };
                if (useFolders && folderStore.folderOf(bare)) {
                    continue;
                }
                if (query.length > 0 && item.name.toLowerCase().indexOf(query) < 0
                        && item.description.toLowerCase().indexOf(query) < 0) {
                    continue;
                }
                const fav = favoritesFirst ? favs.indexOf(folderStore.bare(item.favoriteId).toLowerCase()) : -1;
                list.push({
                    kind: "app", key: "app:" + bare, id: bare, fid: String(item.favoriteId),
                    group: g, row: r, name: item.name, icon: item.icon, fav: fav
                });
            }
        }
        appMap = all;
        if (useFolders) {
            for (const f of folderStore.folders) {
                const inside = f.apps.map(a => all[folderStore.bare(a).toLowerCase()]).filter(e => !!e);
                // The same order as inside the folder: A-Z until the user has dragged one there.
                const icons = (f.custom ? inside : inside.sort((x, y) => x.name.localeCompare(y.name))).map(e => e.icon);
                if (icons.length > 0) {
                    list.push({ kind: "folder", key: "folder:" + f.id, folderId: f.id, name: f.name, icons: icons, fav: -1 });
                }
            }
        }
        // The user's own order (set by dragging); icons without a place yet keep the default order.
        const custom = query.length === 0;
        const rank = {};
        folderStore.order.forEach((k, i) => { rank[k] = i; });
        list.sort((a, b) => {
            if (custom) {
                const ra = rank[a.key] === undefined ? Infinity : rank[a.key];
                const rb = rank[b.key] === undefined ? Infinity : rank[b.key];
                if (ra !== rb) {
                    return ra < rb ? -1 : 1;
                }
            }
            if ((a.fav >= 0) !== (b.fav >= 0)) {
                return a.fav >= 0 ? -1 : 1;
            }
            if (a.fav >= 0 && a.fav !== b.fav) {
                return a.fav - b.fav;
            }
            return a.name.localeCompare(b.name);
        });
        gridEntries = list;
        current = keepCurrent ? Math.min(current, Math.max(0, entries.length - 1)) : 0;
    }

    function launch(index) {
        if (index < 0 || index >= entries.length) {
            return;
        }
        const entry = entries[index];
        if (entry.kind === "folder") {
            folderLayer.openFolder(entry.folderId);
            current = 0;
            return;
        }
        launchApp(entry);
    }

    // Right-click menu of an app tile (folders have none).
    function showAppMenu(entry, scenePos) {
        if (!entry || entry.kind !== "app") {
            return;
        }
        appMenu.target = entry;
        appMenu.show(grid, scenePos, entry.fid, "Open");
    }
    AppContextMenu {
        id: appMenu
        property var target: null
        onOpenRequested: if (target) { grid.launchApp(target); }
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
        function onOrderChanged() { grid.rebuild(true); }
    }
    Connections {
        target: effect.pinStore
        function onPinsChanged() { rebuildTimer.restart(); }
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

    function focusSearch() {
        field.forceActiveFocus();
    }

    function move(delta) {
        current = Math.max(0, Math.min(entries.length - 1, current + delta));
    }

    // Arrow/page keys from the search field. Returns true when handled.
    function navigate(key) {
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

    KWinComponents.WindowModel {
        id: stripWindows
    }
    WorkspaceStrip {
        id: gridStrip
        visible: grid.stripOn
        windowModel: stripWindows
        scaleOverride: effect.configuration.GridWorkspaceScale
        width: grid.width
        height: thickness
        // Clear of the edge when it is above the applications; below them its band already ends in the gap.
        y: grid.areaY + grid.rects[Constants.GridElement.Thumbnails].y
            + (Constants.sideOf(true, grid.order, Constants.GridElement.Thumbnails, Constants.GridElement.Apps) === Constants.Placement.Top
                ? grid.edgeGap : 0)
        z: 5
    }

    PlasmaExtras.SearchField {
        id: field
        // Switched off it keeps the focus, since it handles the grid's keys: parked out of sight and read-only.
        y: grid.searchShown ? grid.areaY + grid.rects[Constants.GridElement.Search].y + grid.fieldPad : -2 * height
        opacity: grid.searchShown ? 1 : 0
        readOnly: !grid.searchShown
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 20)
        focus: true
        text: effect.gridText
        onTextChanged: effect.gridText = text

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Return:
            case Qt.Key_Enter:
                grid.launch(grid.current);
                break;
            case Qt.Key_F2:
                if (!grid.inFolder) { return; }
                folderHeader.edit();
                break;
            case Qt.Key_Menu:
                // The keyboard way to the context menu of the selected app (below the search field).
                grid.showAppMenu(grid.entries[grid.current], grid.searchShown ? field.mapToItem(null, field.width / 2, field.height + 8)
                                                                              : grid.mapToItem(null, grid.width / 2, grid.bodyTop));
                event.accepted = true;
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
        property double pressStamp: 0
        onPressedChanged: if (pressed) { pressStamp = Date.now(); }
        // A cell stamps on press as well; a cell stamp from this gesture means it is not empty space.
        // In a folder it goes back (or just ends a rename) instead of closing the grid.
        onTapped: {
            if (effect.claimStamp >= pressStamp - 100) {
                return;
            }
            if (folderHeader.editing) {
                grid.focusSearch();
            } else if (grid.inFolder) {
                folderLayer.close();
            } else {
                effect.deactivate();
            }
        }
    }

    // Under the tiles (their own drop areas win): a drop on empty space puts the icon last.
    DropArea {
        x: grid.areaX
        y: grid.bodyTop
        width: grid.width - grid.areaX
        height: grid.bodyBottom - grid.bodyTop
        z: -1
        keys: ["vantage-app"]
        enabled: grid.folderLayer.dragging
        onDropped: drop => {
            drop.accept();
            grid.folderLayer.dropAtEnd();
        }
    }

    FolderHeader {
        id: folderHeader
        visible: grid.inFolder
        folderLayer: grid.folderLayer
        x: body.x
        y: grid.appsTop
        width: body.width
        height: implicitHeight
        opacity: body.opacity
        scale: body.scale
        transform: Translate { y: folderLayer.look.shift * body.height }
        onDone: grid.focusSearch()
    }

    Loader {
        id: body
        x: grid.areaX + grid.sideMargin
        y: grid.bodyTop
        width: grid.bodyW
        height: grid.bodyBottom - grid.bodyTop
        opacity: folderLayer.look.opacity
        scale: folderLayer.look.scale
        transform: Translate { y: folderLayer.look.shift * body.height }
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
        // Back selects the folder's tile again.
        onClosed: id => {
            const at = grid.gridEntries.findIndex(e => e.key === "folder:" + id);
            grid.current = at >= 0 ? at : Math.max(0, Math.min(grid.current, grid.gridEntries.length - 1));
        }
    }
}
