/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// A row (or column) of workspace thumbnails. Fixed thickness; tiles shrink
// when there are too many to fit along the strip.
Item {
    id: strip

    required property KWinComponents.WindowModel windowModel
    property bool vertical: false
    // WorkspaceThumbnailScale is the tile height as a percent of the screen's
    // shorter side; 0 hides the strip and gives its space back to the layout.
    // scaleOverride > 0 sets the size in percent instead (the app grid's own strip).
    property real scaleOverride: 0
    readonly property int scaleSetting: effect.configuration.WorkspaceThumbnailScaleAuto ? -1 : effect.configuration.WorkspaceThumbnailScale
    readonly property real scalePercent: scaleOverride > 0 ? scaleOverride
        : Constants.stripScale(scaleSetting, effect.configuration.WorkspaceBoxes, effect.configuration.ShowStripWithBoxes)
    readonly property real baseHeight: scalePercent / 100
        * Math.min(targetScreen.geometry.width, targetScreen.geometry.height)
    // Thickness of the strip across its short axis, before padding.
    readonly property real tileThickness: vertical ? baseHeight * aspect : baseHeight
    readonly property real thickness: scalePercent > 0 ? tileThickness + spacing * 2 : 0

    readonly property real aspect: targetScreen.geometry.width / targetScreen.geometry.height
    readonly property int count: Math.max(tiles.count, 1)
    readonly property real spacing: effect.configuration.WorkspaceThumbnailSpacing
    readonly property real longAxis: vertical ? height : width
    readonly property real fit: tileThickness <= 0 ? 0 : Math.min(1, (longAxis - spacing * (count + 1)) /
        (count * (vertical ? tileThickness / aspect : tileThickness * aspect)))
    readonly property real tileWidth: (vertical ? tileThickness : tileThickness * aspect) * fit
    readonly property real tileHeight: (vertical ? tileThickness / aspect : tileThickness) * fit

    KWinComponents.VirtualDesktopModel {
        id: desktopModel
    }

    Grid {
        anchors.centerIn: parent
        flow: strip.vertical ? Grid.TopToBottom : Grid.LeftToRight
        rows: strip.vertical ? strip.count : 1
        columns: strip.vertical ? 1 : strip.count
        spacing: strip.spacing

        Repeater {
            id: tiles
            model: desktopModel

            WorkspaceTile {
                width: strip.tileWidth
                height: strip.tileHeight
                windowModel: strip.windowModel
                backgroundMode: effect.configuration.WorkspaceBackground
                miniWindows: effect.configuration.MiniWindows
                radius: effect.configuration.WorkspaceThumbnailRadius
                labelMode: effect.configuration.WorkspaceThumbnailLabels
                closeButton: effect.configuration.WorkspaceThumbnailCloseButton
                desktopCount: strip.count
            }
        }
    }
}
