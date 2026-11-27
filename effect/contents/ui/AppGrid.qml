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
    readonly property int columns: Math.max(2, effect.configuration.GridColumns)
    readonly property bool favoritesFirst: effect.configuration.GridShowFavoritesFirst
    readonly property bool paged: effect.configuration.GridMode === Constants.GridMode.Pages
    property var entries: []
    property int current: 0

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
    readonly property real bodyH: bodyBottom - bodyTop - (paged ? dotsHeight : 0)
    readonly property real dotsHeight: Kirigami.Units.gridUnit * 2
    readonly property real labelHeight: labelMetrics.height * 2
    readonly property real cellOverhead: labelHeight + Kirigami.Units.smallSpacing
                                         + 2 * (Kirigami.Units.largeSpacing + Kirigami.Units.smallSpacing / 2)
    readonly property real baseIcon: Math.min(
        effect.configuration.GridIconSize * Math.max(0.75, Math.min(2, height / 1080)),
        bodyW / columns / 1.4)
    readonly property bool fixedRows: paged && effect.configuration.GridRows > 0
    readonly property int rows: !paged ? 0 : fixedRows ? effect.configuration.GridRows
                                : Math.max(1, Math.floor(bodyH / (baseIcon + cellOverhead)))
    readonly property real cellH: !paged ? baseIcon + cellOverhead
                                : Math.min(bodyH / rows, (baseIcon + cellOverhead) * 1.4)
    readonly property real iconPx: fixedRows ? Math.max(16, Math.min(baseIcon, cellH - cellOverhead)) : baseIcon
    readonly property real cellW: Math.min(bodyW / columns, iconPx * 2.4)

    FontMetrics {
        id: labelMetrics
        font: Kirigami.Theme.defaultFont
    }
    DockInsets {
        id: insets
    }

    // Rebuild the visible list: filter by name or description, favorites first, else A-Z.
    // Kicker's model is grouped by category, so walk groups, then apps.
    function rebuild() {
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
                if (query.length > 0 && item.name.toLowerCase().indexOf(query) < 0
                        && item.description.toLowerCase().indexOf(query) < 0) {
                    continue;
                }
                const fav = favoritesFirst ? favs.indexOf(String(item.favoriteId).toLowerCase()) : -1;
                list.push({ group: g, row: r, name: item.name, icon: item.icon, fav: fav });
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
        current = 0;
    }

    function launch(index) {
        if (index < 0 || index >= entries.length) {
            return;
        }
        const entry = entries[index];
        appsModel.modelForRow(entry.group).trigger(entry.row, "", null);
        effect.deactivate();
    }

    Component.onCompleted: {
        rebuild();
        field.forceActiveFocus();
    }
    Connections {
        target: effect
        function onGridTextChanged() { grid.rebuild(); }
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
        if (body.item && body.item.navigate(key)) {
            return true;
        }
        switch (key) {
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
                grid.launch(grid.current);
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
            default:
                return;
            }
            event.accepted = true;
        }
    }

    // Click on empty space closes, like the overview backdrop (the grid view sits above it).
    TapHandler {
        onTapped: effect.deactivate()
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
}
