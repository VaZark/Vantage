/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Results come from Plasma's KRunner through org.kde.milou, as in
    SearchResults.qml and KWin's Overview effect. The layout imitates GNOME
    Shell's search view.
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.milou as Milou

// Dedicated search view: replaces the overview body while a query is typed.
// A centred search entry, then one centred column of provider groups (provider
// icon on the left, result rows on the right). Up/Down/Tab move through all
// results across groups, Enter runs the selection.
FocusScope {
    id: view

    // Rows shown per group before the "N more" expander.
    readonly property int collapsedRows: 5
    readonly property real columnWidth: Math.max(Kirigami.Units.gridUnit * 20,
        Math.min(width * 0.9, Math.round(680 * Math.max(1, height / 1080))))

    // [{category, rank, icon, plain, rows: [{src, title, subtitle, icon}]}], apps first.
    property var groups: []
    // Visible rows across groups, in navigation order.
    property var flat: []
    property int currentIndex: 0
    property var expanded: ({})
    property bool runWhenReady: false
    property bool refined: false

    // Rank: Applications, Files, Settings, Calculator/units, Other, Windows (shown calculator, then in this order).
    function rankOf(category) {
        const c = String(category).toLowerCase();
        if (/window/.test(c)) return 5;
        if (/application|app/.test(c)) return 0;
        const documentWords = new RegExp("document|file|folder|director|bookmark|place|recent|image|audio|video|"
            + "spreadsheet|presentation|text|archive|pdf|source|markdown|python|script");
        if (documentWords.test(c)) return 1;
        if (/setting|system/.test(c)) return 2;
        if (/calc|unit|convert|date|time/.test(c)) return 3;
        return 4;
    }
    readonly property var groupIcons: ["applications-all", "folder-documents", "preferences-system",
        "accessories-calculator", "", "preferences-system-windows"]

    function rebuild() {
        if (effect.searchText.length === 0) {
            return; // keep the last results visible while the view fades out
        }
        const byCat = {};
        const list = [];
        for (let i = 0; i < resultModel.rowCount(); ++i) {
            const idx = resultModel.index(i, 0);
            const category = String(resultModel.data(idx, Milou.ResultsModel.CategoryRole));
            const rank = rankOf(category);
            if (rank === 5 && !effect.configuration.SearchIncludeWindows) {
                continue;
            }
            // One group per kind: file results arrive in many mime-type categories.
            let group = byCat[rank];
            if (!group) {
                group = { category: String(rank), rank: rank, icon: view.groupIcons[rank], plain: rank === 3, rows: [] };
                byCat[rank] = group;
                list.push(group);
            }
            const icon = resultModel.data(idx, Qt.DecorationRole);
            group.rows.push({
                src: i,
                title: String(resultModel.data(idx, Qt.DisplayRole)),
                subtitle: String(resultModel.data(idx, Milou.ResultsModel.SubtextRole) || ""),
                icon: icon === undefined ? "" : icon
            });
        }
        // An exact calculator/unit answer goes first, as in GNOME; windows last.
        list.sort((a, b) => (a.rank === 3 ? -1 : a.rank) - (b.rank === 3 ? -1 : b.rank));
        for (const g of list) {
            if (!g.icon && g.rows.length > 0) {
                g.icon = g.rows[0].icon;
            }
        }
        view.groups = list;
        updateFlat();
        if (runWhenReady && flat.length > 0) {
            runWhenReady = false;
            runCurrent();
        }
    }

    function visibleCount(group) {
        return expanded[group.category] ? group.rows.length : Math.min(group.rows.length, collapsedRows);
    }

    function updateFlat() {
        const out = [];
        for (const g of groups) {
            for (let r = 0; r < visibleCount(g); ++r) {
                out.push(g.rows[r]);
            }
        }
        flat = out;
        currentIndex = Math.min(currentIndex, Math.max(0, out.length - 1));
    }

    function expand(category) {
        const e = Object.assign({}, expanded);
        e[category] = true;
        expanded = e;
        updateFlat();
    }

    function move(delta) {
        if (flat.length === 0) return;
        currentIndex = (currentIndex + delta + flat.length) % flat.length;
    }

    function runCurrent() {
        if (flat.length === 0) {
            runWhenReady = resultModel.querying; // Enter before the first results arrive
            return;
        }
        runRow(flat[currentIndex]);
    }

    function runRow(row) {
        refined = false;
        resultModel.run(resultModel.index(row.src, 0));
        // run() is false for results that only copy (calculator) as well as for query
        // refinements; close unless the runner asked to change the query.
        if (!refined) {
            // Closing clears the query and resets the model, so let this call finish first.
            Qt.callLater(effect.deactivate);
        }
    }

    // Scroll (smoothly) the minimum distance that shows the selected row completely.
    function ensureVisible(item) {
        const y = item.mapToItem(content, 0, 0).y;
        const cur = scroller.running ? scroller.target : flick.contentY;
        const pad = Kirigami.Units.largeSpacing;
        if (y < cur) {
            scroller.animateTo(y - pad);
        } else if (y + item.height > cur + flick.height) {
            scroller.animateTo(y + item.height - flick.height + pad);
        }
    }

    Milou.ResultsModel {
        id: resultModel
        limit: effect.configuration.SearchMaxResults
        // Bind the query only after init, or the model makes its own RunnerManager.
        property bool initialized: false
        queryString: initialized ? effect.searchText : ""
        Component.onCompleted: initialized = true

        onQueryStringChangeRequested: queryString => {
            view.refined = true;
            effect.searchText = queryString;
        }
        onQueryStringChanged: {
            view.expanded = ({});
            view.currentIndex = 0;
        }
        onModelReset: Qt.callLater(view.rebuild)
        onRowsInserted: Qt.callLater(view.rebuild)
        onRowsRemoved: Qt.callLater(view.rebuild)
        onDataChanged: Qt.callLater(view.rebuild)
        onLayoutChanged: Qt.callLater(view.rebuild)
        onQueryingChanged: Qt.callLater(view.rebuild)
    }

    Keys.onPressed: event => handleKey(event)

    function handleKey(event) {
        switch (event.key) {
        case Qt.Key_Down:
        case Qt.Key_Tab:
            move(1);
            break;
        case Qt.Key_Up:
        case Qt.Key_Backtab:
            move(-1);
            break;
        case Qt.Key_PageDown:
            currentIndex = Math.min(Math.max(0, flat.length - 1), currentIndex + 10);
            break;
        case Qt.Key_PageUp:
            currentIndex = Math.max(0, currentIndex - 10);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            runCurrent();
            break;
        case Qt.Key_Right:
            // Right at the end of the text expands the selected result's group.
            if (searchBar.field.cursorPosition < searchBar.field.length || flat.length === 0) {
                return;
            }
            for (const g of groups) {
                if (flat[currentIndex] && g.rows.some(x => x.src === flat[currentIndex].src) && g.rows.length > visibleCount(g)) {
                    expand(g.category);
                }
            }
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    // Absorbs clicks so the hidden overview underneath is not reachable.
    MouseArea {
        anchors.fill: parent
        onClicked: effect.searchText = ""
    }

    SearchBar {
        id: searchBar
        onKeyPressed: event => view.handleKey(event)
        anchors.top: parent.top
        anchors.topMargin: Kirigami.Units.gridUnit * 2
        anchors.left: parent.left
        anchors.right: parent.right
        Component.onCompleted: {
            field.forceActiveFocus();
            field.cursorPosition = field.length;
        }
    }

    Flickable {
        id: flick
        anchors.top: searchBar.bottom
        anchors.topMargin: Kirigami.Units.gridUnit
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: view.columnWidth
        contentWidth: width
        contentHeight: content.height + Kirigami.Units.gridUnit * 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: content
            width: flick.width
            spacing: Kirigami.Units.largeSpacing * 2

            Repeater {
                model: view.groups

                delegate: Item {
                    id: group
                    required property var modelData
                    readonly property int shown: view.visibleCount(modelData)
                    width: content.width
                    height: rows.height

                    Kirigami.Icon {
                        visible: !group.modelData.plain
                        source: group.modelData.icon
                        width: Kirigami.Units.iconSizes.medium
                        height: width
                        anchors.left: parent.left
                        anchors.leftMargin: Kirigami.Units.smallSpacing
                        y: Kirigami.Units.gridUnit * 0.9
                    }

                    Column {
                        id: rows
                        anchors.left: parent.left
                        anchors.leftMargin: group.modelData.plain ? 0 : Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing * 2
                        anchors.right: parent.right

                        Repeater {
                            model: group.shown

                            delegate: SearchResultRow {
                                id: resultRow
                                required property int index
                                readonly property var rowData: group.modelData.rows[index]
                                width: rows.width
                                result: rowData
                                plain: group.modelData.plain
                                selected: view.currentIndex < view.flat.length && view.flat[view.currentIndex].src === rowData.src
                                onSelectedChanged: if (selected) view.ensureVisible(resultRow)
                                onHovered: view.currentIndex = view.flat.findIndex(f => f.src === rowData.src)
                                onClicked: view.runRow(rowData)
                            }
                        }

                        Item {
                            visible: group.modelData.rows.length > group.shown
                            width: rows.width
                            height: moreLabel.implicitHeight + Kirigami.Units.largeSpacing * 2
                            Text {
                                id: moreLabel
                                anchors.left: parent.left
                                anchors.leftMargin: Kirigami.Units.largeSpacing
                                anchors.verticalCenter: parent.verticalCenter
                                text: (group.modelData.rows.length - group.shown) + " more"
                                color: Kirigami.Theme.highlightColor
                                font: Kirigami.Theme.defaultFont
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: view.expand(group.modelData.category)
                            }
                        }
                    }
                }
            }
        }
    }

    WheelScroller {
        id: scroller
        flickable: flick
        notchPx: Kirigami.Units.gridUnit * 4
    }

    OverlayScrollBar {
        flickable: flick
        anchors.left: flick.right
        anchors.leftMargin: Kirigami.Units.smallSpacing
        anchors.top: flick.top
        anchors.bottom: flick.bottom
        width: Kirigami.Units.smallSpacing * 1.5
    }

    Text {
        visible: view.groups.length === 0 && !resultModel.querying
        anchors.centerIn: parent
        text: "No results"
        color: Kirigami.Theme.textColor
        opacity: 0.6
        font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.5
    }
}
