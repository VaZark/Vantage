/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

// GNOME-style application grid for one output. The app list, ordering and launch
// come from Plasma's own Kicker AppsModel (shared, created in main.qml); this item
// only filters, orders favorites first and lays the entries out.
FocusScope {
    id: grid

    readonly property var appsModel: effect.appsModel
    readonly property int columns: Math.max(2, effect.configuration.GridColumns)
    readonly property bool favoritesFirst: effect.configuration.GridShowFavoritesFirst
    property var entries: []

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
        view.currentIndex = 0;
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

    PlasmaExtras.SearchField {
        id: field
        anchors.top: parent.top
        anchors.topMargin: Kirigami.Units.gridUnit * 2
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 20)
        focus: true
        text: effect.gridText
        onTextChanged: effect.gridText = text

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Return:
            case Qt.Key_Enter:
                grid.launch(view.currentIndex);
                break;
            case Qt.Key_Down:
                view.moveCurrentIndexDown();
                break;
            case Qt.Key_Up:
                view.moveCurrentIndexUp();
                break;
            case Qt.Key_Left:
                if (!text.length || field.cursorPosition === 0) { view.moveCurrentIndexLeft(); } else { return; }
                break;
            case Qt.Key_Right:
                if (!text.length || field.cursorPosition === text.length) { view.moveCurrentIndexRight(); } else { return; }
                break;
            default:
                return;
            }
            event.accepted = true;
        }
    }

    GridView {
        id: view
        anchors.top: field.bottom
        anchors.topMargin: Kirigami.Units.gridUnit
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - Kirigami.Units.gridUnit * 4, cellWidth * grid.columns)
        cellWidth: Math.floor(Math.min(grid.width - Kirigami.Units.gridUnit * 4,
                                       Kirigami.Units.gridUnit * 8 * grid.columns) / grid.columns)
        cellHeight: Kirigami.Units.iconSizes.huge + Kirigami.Units.gridUnit * 3
        clip: true
        model: grid.entries
        keyNavigationEnabled: false
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        highlight: Rectangle {
            radius: Kirigami.Units.cornerRadius
            color: Kirigami.Theme.highlightColor
            opacity: 0.35
        }

        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: view.cellWidth
            height: view.cellHeight

            Column {
                anchors.centerIn: parent
                spacing: Kirigami.Units.smallSpacing
                width: parent.width - Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Kirigami.Units.iconSizes.huge
                    height: width
                    source: cell.modelData.icon
                }
                Text {
                    width: parent.width
                    text: cell.modelData.name
                    color: Kirigami.Theme.textColor
                    font: Kirigami.Theme.defaultFont
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                }
            }

            HoverHandler {
                onHoveredChanged: if (hovered) { view.currentIndex = cell.index; }
            }
            TapHandler {
                onTapped: grid.launch(cell.index)
            }
        }
    }

    // Click on empty space closes, like the overview backdrop (the grid view sits above it).
    TapHandler {
        onTapped: effect.deactivate()
    }
}
