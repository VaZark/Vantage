// SPDX-License-Identifier: GPL-2.0-or-later
// One page per section of settings/groups.json, after General (the applet's own options).
import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "configure"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Overview")
        icon: "view-grid"
        source: "configOverview.qml"
    }
    ConfigCategory {
        name: i18n("Workspaces")
        icon: "virtual-desktops"
        source: "configWorkspaces.qml"
    }
    ConfigCategory {
        name: i18n("Workspace thumbnails")
        icon: "preferences-desktop-virtual"
        source: "configWorkspaceThumbnails.qml"
    }
    ConfigCategory {
        name: i18n("Workspace dots")
        icon: "view-more-horizontal-symbolic"
        source: "configWorkspaceDots.qml"
    }
    ConfigCategory {
        name: i18n("Search")
        icon: "edit-find"
        source: "configSearch.qml"
    }
    ConfigCategory {
        name: i18n("Dock")
        icon: "dock-bottom"
        source: "configDock.qml"
    }
    ConfigCategory {
        name: i18n("Panels")
        icon: "configure-toolbars"
        source: "configPanels.qml"
    }
    ConfigCategory {
        name: i18n("Application grid")
        icon: "view-app-grid-symbolic"
        source: "configApplicationGrid.qml"
    }
    ConfigCategory {
        name: i18n("Animation")
        icon: "preferences-desktop-effects"
        source: "configAnimation.qml"
    }
    ConfigCategory {
        name: i18n("Keys")
        icon: "preferences-desktop-keyboard-shortcut"
        source: "configKeys.qml"
    }
    ConfigCategory {
        name: i18n("Behaviour")
        icon: "preferences-system-windows-behavior"
        source: "configBehaviour.qml"
    }
    ConfigCategory {
        name: i18n("Reset and dock")
        icon: "edit-reset"
        source: "configActions.qml"
    }
}
