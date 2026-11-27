// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.dbus as DBus

// A panel button for Plasma's own "Show Logout Screen" (the Ctrl+Alt+Del screen: shut down,
// restart, log out). Click opens it; nothing is reimplemented, it only calls the session's
// LogoutPrompt service.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.title: "Power"
    toolTipMainText: "Shut down, restart or log out"

    fullRepresentation: MouseArea {
        id: area
        hoverEnabled: true
        implicitWidth: Kirigami.Units.iconSizes.smallMedium
        implicitHeight: implicitWidth
        Layout.minimumWidth: implicitWidth
        onClicked: DBus.SessionBus.asyncCall({
            service: "org.kde.LogoutPrompt", path: "/LogoutPrompt",
            iface: "org.kde.LogoutPrompt", member: "promptAll", arguments: []
        })
        Kirigami.Icon {
            anchors.fill: parent
            source: "system-shutdown"
            active: area.containsMouse
        }
    }
}
