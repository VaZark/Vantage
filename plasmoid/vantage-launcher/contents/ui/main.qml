// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.dbus as DBus

PlasmoidItem {
    id: root
    activationTogglesExpanded: false
    preferredRepresentation: fullRepresentation

    function activateVantage() {
        DBus.SessionBus.asyncCall({
            service: "org.kde.kglobalaccel", path: "/component/kwin",
            iface: "org.kde.kglobalaccel.Component", member: "invokeShortcut",
            arguments: ["VantageLauncherActivate"]
        });
    }

    Connections {
        target: Plasmoid
        function onActivated() { root.activateVantage(); }
    }

    fullRepresentation: Kirigami.Icon {
        source: Plasmoid.icon
        Layout.minimumWidth: Kirigami.Units.iconSizes.small
        Layout.minimumHeight: Kirigami.Units.iconSizes.small
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: Plasmoid.title
        Accessible.onPressAction: root.activateVantage()
        Keys.onSpacePressed: root.activateVantage()
        Keys.onReturnPressed: root.activateVantage()
        MouseArea {
            anchors.fill: parent
            onClicked: root.activateVantage()
        }
    }
}
