// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.plasma.workspace.dbus as DBus

// GNOME Shell style workspace indicator for a panel: one small dot per
// workspace, a wide pill for the current one. Clicking the pill (or the space around the
// dots) opens the Gnomify overview, clicking another dot switches to it, scroll cycles.
// The drawing mirrors effect/contents/ui/WorkspaceDots.qml; keep them alike.
PlasmoidItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property var ids: vdi.desktopIds
    readonly property int currentIndex: ids.indexOf(vdi.currentDesktop)

    readonly property real dotSize: Math.round(Kirigami.Units.gridUnit * 0.5)
    readonly property real pillLength: Math.round(dotSize * 2.6)
    readonly property real gap: Math.round(dotSize * 0.7)
    readonly property real along: Math.max(0, ids.length - 1) * (dotSize + gap) + pillLength

    TaskManager.VirtualDesktopInfo {
        id: vdi
    }

    function switchTo(index) {
        DBus.SessionBus.asyncCall({
            service: "org.kde.KWin", path: "/KWin", iface: "org.kde.KWin",
            member: "setCurrentDesktop", arguments: [new DBus.int32(index + 1)]
        });
    }

    function openOverview() {
        DBus.SessionBus.asyncCall({
            service: "org.kde.kglobalaccel", path: "/component/kwin",
            iface: "org.kde.kglobalaccel.Component", member: "invokeShortcut",
            arguments: ["GnomifyOverviewOpen"]
        });
    }

    preferredRepresentation: fullRepresentation

    fullRepresentation: Item {
        id: view
        readonly property real margin: root.dotSize
        implicitWidth: root.vertical ? root.dotSize + margin * 2 : root.along + margin * 2
        implicitHeight: root.vertical ? root.along + margin * 2 : root.dotSize + margin * 2
        Layout.minimumWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight

        // Like GNOME's Activities corner: clicking the indicator (the pill, or the empty space
        // around the dots) shows the overview; clicking another dot still switches to it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: mouse => {
                if (mouse.button === Qt.LeftButton || Plasmoid.configuration.middleClickOverview) {
                    root.openOverview();
                }
            }
        }

        Grid {
            anchors.centerIn: parent
            flow: root.vertical ? Grid.TopToBottom : Grid.LeftToRight
            spacing: root.gap

            Repeater {
                model: root.ids.length

                Rectangle {
                    id: dot
                    required property int index
                    readonly property bool isCurrent: index === root.currentIndex
                    readonly property real length: isCurrent ? root.pillLength : root.dotSize
                    readonly property real grow: mouse.containsMouse && !isCurrent ? 1.25 : 1

                    width: (root.vertical ? root.dotSize : length) * grow
                    height: (root.vertical ? length : root.dotSize) * grow
                    radius: Math.min(width, height) / 2
                    color: Kirigami.Theme.textColor
                    opacity: isCurrent ? 0.95 : (mouse.containsMouse ? 0.7 : 0.4)

                    Behavior on width { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        anchors.margins: -root.gap / 2
                        hoverEnabled: true
                        onClicked: dot.isCurrent ? root.openOverview() : root.switchTo(dot.index)
                    }
                }
            }
        }

        // One handler with a short lockout after each step, the same behaviour as the overview
        // (GNOME): a flick or a free-spinning wheel moves one workspace, not several, and a
        // touchpad has to travel a distance first.
        WheelHandler {
            property real accumulated: 0
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                const touchpad = event.pixelDelta.x !== 0 || event.pixelDelta.y !== 0;
                const src = touchpad ? event.pixelDelta : event.angleDelta;
                const d = src.y !== 0 ? src.y : src.x;
                if (d === 0 || wheelLimit.running) return;
                accumulated += d;
                if (Math.abs(accumulated) < (touchpad ? 80 : 1)) return;
                const step = accumulated > 0 ? -1 : 1;
                accumulated = 0;
                const n = root.ids.length;
                if (n > 0 && root.currentIndex >= 0) {
                    root.switchTo(((root.currentIndex + step) % n + n) % n);
                    wheelLimit.start();
                }
            }
        }
        Timer {
            id: wheelLimit
            interval: 250
        }
    }
}
