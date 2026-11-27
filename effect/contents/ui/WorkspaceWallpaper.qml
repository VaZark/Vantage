/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

// The wallpaper of one workspace: its own image from WorkspaceWallpapers when
// one is set and loads, else Plasma's wallpaper. Plasma keeps wallpapers per
// activity, so KWinComponents.DesktopBackground cannot tell workspaces apart.
//
// Painted in place by default. With `asTexture` it paints nothing and hands
// the image out as `texture`, to be used as a source (e.g. ShadowedTexture).
// Qt does not render the children of an invisible item, so only the leaf
// items are hidden and this root stays visible.
Item {
    id: root

    required property KWinComponents.VirtualDesktop desktop
    property bool asTexture: false

    readonly property string source: {
        const list = effect.configuration.WorkspaceWallpapers;
        const index = desktop ? KWinComponents.Workspace.desktops.indexOf(desktop) : -1;
        return list && index >= 0 && index < list.length ? Constants.wallpaperUrl(list[index]) : "";
    }
    readonly property bool custom: source !== "" && image.status === Image.Ready
    readonly property Item texture: custom ? image : fallback.item

    Loader {
        id: fallback
        anchors.fill: parent
        active: !root.custom
        sourceComponent: KWinComponents.DesktopBackground {
            activity: KWinComponents.Workspace.currentActivity
            desktop: root.desktop
            outputName: targetScreen.name
            visible: !root.asTexture
        }
    }

    // Plasma's default fill mode (crop). sourceSize keeps the texture small:
    // these are often 5K images shown in a thumbnail. Aspect is preserved.
    Image {
        id: image
        anchors.fill: parent
        visible: !root.asTexture && root.custom
        source: root.source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.min(Math.max(root.width, 1), 2560)
    }
}
