/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Search field as in KWin's Overview effect (src/plugins/overview/Main.qml,
    SPDX-FileCopyrightText: 2021 Vlad Zahorodnii, 2023 Niccolo Venerandi, GPL-2.0-or-later).
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.extras as PlasmaExtras

// Plasma search field bound to the effect-wide search text.
Item {
    id: bar

    readonly property alias field: searchField
    // Every key press, before the field handles it (SearchView uses this for Tab, Up, Down, Enter).
    signal keyPressed(var event)
    implicitHeight: searchField.height + Kirigami.Units.largeSpacing * 2

    PlasmaExtras.SearchField {
        id: searchField
        anchors.centerIn: parent
        width: Math.min(parent.width, Kirigami.Units.gridUnit * 20)
        focus: true
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: event => bar.keyPressed(event)
        text: effect.searchText
        // not onTextEdited so that the field always stays in sync with the effect
        onTextChanged: effect.searchText = text
    }
}
