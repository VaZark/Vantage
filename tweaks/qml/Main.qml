// SPDX-License-Identifier: GPL-2.0-or-later
// Vantage Tweaks: every control is generated from the effect schema (bridge.load()).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: root

    property var entries: []
    property var groupNames: []
    property string status: ""

    title: "Vantage Tweaks"
    width: Kirigami.Units.gridUnit * 36
    height: Kirigami.Units.gridUnit * 34

    // True while the "<key>Auto" switch of a setting is on (its number is then ignored).
    function autoOn(key) {
        for (var i = 0; i < entries.length; ++i) {
            if (entries[i].key === key + "Auto") {
                return entries[i].value === "true"
            }
        }
        return false
    }

    function reload() {
        entries = JSON.parse(bridge.load())
        var names = []
        for (var i = 0; i < entries.length; ++i) {
            if (names.indexOf(entries[i].group) < 0)
                names.push(entries[i].group)
        }
        groupNames = names
    }
    function entriesIn(group) {
        return entries.filter(function (e) { return e.group === group })
    }
    function report(err) {
        status = err === "" ? "Saved. KWin reloaded." : "Error: " + err
        reload()
    }
    Component.onCompleted: reload()

    pageStack.initialPage: Kirigami.ScrollablePage {
        title: "Vantage Tweaks"
        actions: [
            Kirigami.Action {
                text: "Apply dock…"
                icon.name: "view-dock"
                onTriggered: { dockText.text = bridge.dockDryRun(); dockDialog.open() }
            },
            Kirigami.Action {
                text: "Reset all"
                icon.name: "edit-reset"
                onTriggered: resetAllDialog.open()
            }
        ]

        ColumnLayout {
            spacing: Kirigami.Units.largeSpacing

            Kirigami.InlineMessage {
                Layout.fillWidth: true
                visible: root.status !== ""
                type: root.status.indexOf("Error") === 0 ? Kirigami.MessageType.Error : Kirigami.MessageType.Positive
                text: root.status
            }

            Repeater {
                model: root.groupNames
                delegate: ColumnLayout {
                    id: section
                    required property string modelData
                    Layout.fillWidth: true

                    Kirigami.Heading {
                        level: 3
                        text: section.modelData
                    }
                    Kirigami.Separator { Layout.fillWidth: true }

                    Repeater {
                        model: root.entriesIn(section.modelData)
                        delegate: RowLayout {
                            id: row
                            required property var modelData
                            readonly property bool isDefault: modelData.value === modelData.default
                            Layout.fillWidth: true

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: row.modelData.label
                                wrapMode: Text.WordWrap
                                font.bold: !row.isDefault
                            }
                            Loader {
                                property var entry: row.modelData
                                sourceComponent: row.modelData.type === "Bool" ? boolEditor
                                    : row.modelData.type === "Enum" ? enumEditor
                                    : row.modelData.type === "Int" ? intEditor
                                    : row.modelData.key.endsWith("Tint") ? colorEditor : stringEditor
                            }
                            QQC2.ToolButton {
                                icon.name: "edit-undo"
                                enabled: !row.isDefault
                                QQC2.ToolTip.text: "Reset to default (" + row.modelData.default + ")"
                                QQC2.ToolTip.visible: hovered
                                onClicked: root.report(bridge.resetKey(row.modelData.key))
                            }
                        }
                    }
                }
            }

            Kirigami.Heading {
                level: 3
                text: "Super key"
            }
            Kirigami.Separator { Layout.fillWidth: true }
            RowLayout {
                Layout.fillWidth: true
                QQC2.Label {
                    id: superState
                    Layout.fillWidth: true
                    text: bridge.superKey("status")
                }
                QQC2.Button {
                    text: "Vantage takes Super…"
                    onClicked: { superDialog.action = "take"; superDialog.open() }
                }
                QQC2.Button {
                    text: "Restore launcher…"
                    onClicked: { superDialog.action = "restore"; superDialog.open() }
                }
            }
        }
    }

    Component {
        id: boolEditor
        QQC2.Switch {
            checked: entry.value === "true"
            onToggled: root.report(bridge.setValue(entry.key, checked ? "true" : "false"))
        }
    }
    Component {
        id: enumEditor
        QQC2.ComboBox {
            model: entry.choices
            currentIndex: entry.choices.indexOf(entry.value)
            onActivated: root.report(bridge.setValue(entry.key, entry.choices[currentIndex]))
        }
    }
    Component {
        id: stringEditor
        QQC2.TextField {
            text: entry.value
            onEditingFinished: root.report(bridge.setValue(entry.key, text))
        }
    }
    // A colour setting: a swatch that opens the system colour dialog, greyed out while its
    // "Follow the theme" switch is on.
    Component {
        id: colorEditor
        QQC2.Button {
            id: swatch
            enabled: !root.autoOn(entry.key)
            implicitWidth: Kirigami.Units.gridUnit * 7
            text: entry.value
            icon.name: "color-management"
            display: QQC2.AbstractButton.TextBesideIcon
            background: Rectangle {
                color: entry.value
                border.width: 1
                border.color: Kirigami.Theme.textColor
                radius: Kirigami.Units.cornerRadius
            }
            contentItem: Text {
                text: swatch.text
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Qt.color(entry.value).hslLightness > 0.5 ? "black" : "white"
            }
            onClicked: colorDialog.open()
            ColorDialog {
                id: colorDialog
                title: "Choose a colour"
                selectedColor: entry.value
                onAccepted: root.report(bridge.setValue(entry.key, selectedColor.toString().substring(0, 7)))
            }
        }
    }
    Component {
        id: intEditor
        QQC2.SpinBox {
            enabled: !root.autoOn(entry.key)
            from: entry.min !== undefined ? entry.min : -999999
            to: entry.max !== undefined ? entry.max : 999999
            value: parseInt(entry.value)
            editable: true
            onValueModified: root.report(bridge.setValue(entry.key, String(value)))
        }
    }

    QQC2.Dialog {
        id: dockDialog
        title: "Dock changes (dry run, nothing applied yet)"
        modal: true
        anchors.centerIn: parent
        width: Math.min(root.width - 40, Kirigami.Units.gridUnit * 34)
        height: Math.min(root.height - 40, Kirigami.Units.gridUnit * 26)
        contentItem: QQC2.ScrollView {
            QQC2.TextArea {
                id: dockText
                readOnly: true
                font.family: "monospace"
                wrapMode: TextEdit.NoWrap
            }
        }
        footer: QQC2.DialogButtonBox {
            QQC2.Button {
                text: "Apply to panel…"
                QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.ActionRole
                onClicked: dockConfirm.open()
            }
            QQC2.Button {
                text: "Close"
                QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.RejectRole
            }
            onRejected: dockDialog.close()
        }
    }
    QQC2.Dialog {
        id: dockConfirm
        title: "Change the real Plasma panel?"
        modal: true
        anchors.centerIn: parent
        standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel
        QQC2.Label { text: "This edits your panel and restarts plasmashell.\nA backup is made first (--backup)." }
        onAccepted: { dockText.text = bridge.dockApply(); dockDialog.title = "Dock result" }
    }
    QQC2.Dialog {
        id: resetAllDialog
        title: "Reset every Vantage option?"
        modal: true
        anchors.centerIn: parent
        standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel
        QQC2.Label { text: "All options return to their defaults." }
        onAccepted: root.report(bridge.resetAll())
    }
    QQC2.Dialog {
        id: superDialog
        property string action: "take"
        title: action === "take" ? "Let Vantage own the Super key?" : "Give Super back to the Plasma launcher?"
        modal: true
        anchors.centerIn: parent
        standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel
        QQC2.Label { text: "This changes your global shortcut bindings (reversible)." }
        onAccepted: { root.status = bridge.superKey(action); superState.text = bridge.superKey("status") }
    }
}
