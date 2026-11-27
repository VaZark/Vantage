/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2

// Right-click menu of an application in the grid or the dock: open it, and pin it to or unpin
// it from the favourites (Plasma's own favourites store, the one the dock and the launcher read).
// Drawn inside the effect's window (Popup.Item): a separate popup window cannot appear over a
// KWin effect.
QQC2.Menu {
    id: menu

    property string favoriteId: ""
    property string openText: "Open"
    readonly property bool pinned: favoriteId.length > 0 && effect.favoritesModel.isFavorite(favoriteId)
    // Re-evaluated after a change (isFavorite is a function call, not a property).
    property int revision: 0
    signal openRequested()

    popupType: QQC2.Popup.Item
    closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside

    // Opens the menu at the pointer; `item` is any item of the effect scene, `scenePos` the click.
    function show(item, scenePos, favId, text) {
        favoriteId = favId || "";
        openText = text || "Open";
        revision++;
        const p = item.mapFromItem(null, scenePos.x, scenePos.y);
        popup(item, p.x, p.y);
    }

    QQC2.MenuItem {
        text: menu.openText
        icon.name: "document-open"
        onTriggered: menu.openRequested()
    }
    QQC2.MenuSeparator {
        visible: menu.favoriteId.length > 0
    }
    QQC2.MenuItem {
        visible: menu.favoriteId.length > 0
        height: visible ? implicitHeight : 0
        text: (menu.revision, effect.favoritesModel.isFavorite(menu.favoriteId)) ? "Unpin from favourites" : "Pin to favourites"
        icon.name: (menu.revision, effect.favoritesModel.isFavorite(menu.favoriteId)) ? "window-unpin" : "window-pin"
        onTriggered: {
            if (effect.favoritesModel.isFavorite(menu.favoriteId)) {
                effect.favoritesModel.removeFavorite(menu.favoriteId);
            } else {
                effect.favoritesModel.addFavorite(menu.favoriteId);
            }
        }
    }
}
