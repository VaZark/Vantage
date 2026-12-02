/*
    SPDX-License-Identifier: GPL-2.0-or-later

    The window types follow the per-desktop heap in KWin's Overview effect
    (src/plugins/overview/Main.qml, SPDX-FileCopyrightText: 2021 Vlad Zahorodnii,
    2023 Niccolo Venerandi, GPL-2.0-or-later).
*/

import org.kde.kwin as KWinComponents

// The windows of one workspace on this screen, minimized ones included. Shared by the window
// grid, the workspace boxes and the thumbnails so they always agree on what a workspace holds.
KWinComponents.WindowFilterModel {
    activity: KWinComponents.Workspace.currentActivity
    screenName: targetScreen.name
    minimizedWindows: true
    windowType: ~KWinComponents.WindowFilterModel.Dock &
                ~KWinComponents.WindowFilterModel.Desktop &
                ~KWinComponents.WindowFilterModel.Notification &
                ~KWinComponents.WindowFilterModel.CriticalNotification
}
