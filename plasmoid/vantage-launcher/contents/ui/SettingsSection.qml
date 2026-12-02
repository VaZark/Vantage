// SPDX-License-Identifier: GPL-2.0-or-later
// One section of the Vantage overview settings, laid out like the Vantage page in System Settings >
// Desktop Effects: a heading per part and a native control per setting. The sections, labels,
// ranges and Automatic switches come from settings/vantage_config.py (the same data that
// generates that page), so a new setting shows up here without a change. A change is written
// to kwinrc at once and KWin is told to reload; the dialog's Apply button is not involved.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support
import "Settings.js" as Settings

KCM.SimpleKCM {
    id: page

    property string section
    property string status: ""
    // Headings and settings of this section in one flat list, the form's order.
    property var items: []

    readonly property string loadCommand: Settings.config(["sections-json"])

    function write(key, value) {
        runner.connectSource(Settings.config(["set", key, String(value)]));
    }

    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: [page.loadCommand]
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source === page.loadCommand) {
                page.show(JSON.parse(data["stdout"]));
            } else {
                page.status = data["exit code"] === 0 ? i18n("Saved. KWin reloaded.") : data["stderr"];
            }
        }
    }

    function show(sections) {
        const found = sections.find(sec => sec.name === section);
        const list = [];
        for (const block of found ? found.blocks : []) {
            if (block.title !== "") {
                list.push({ kind: "heading", title: block.title });
            }
            for (const row of block.rows) {
                list.push(row);
            }
        }
        items = list;
    }

    // Hidden until the rows are built, so the form does not visibly re-layout as they appear.
    QQC2.BusyIndicator {
        anchors.centerIn: parent
        running: page.items.length === 0
        visible: running
    }

    Kirigami.FormLayout {
        opacity: page.items.length > 0 ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: Kirigami.Units.shortDuration }
        }

        Repeater {
            model: page.items
            delegate: Loader {
                required property var modelData
                property var row: modelData
                Kirigami.FormData.isSection: modelData.kind === "heading"
                Kirigami.FormData.label: modelData.kind === "heading" ? modelData.title
                    : modelData.type === "Bool" && modelData.kind === "plain" ? "" : modelData.label + ":"
                Kirigami.FormData.labelAlignment: modelData.kind === "auto" ? Qt.AlignTop : Qt.AlignVCenter
                sourceComponent: modelData.kind === "heading" ? undefined
                    : modelData.kind === "auto" ? autoEditor
                    : modelData.type === "Bool" ? boolEditor
                    : modelData.type === "Enum" ? enumEditor
                    : modelData.type === "Int" ? intEditor
                    : modelData.type === "Color" ? colorEditor
                    : modelData.type === "Stack" ? stackEditor : stringEditor
            }
        }

        QQC2.Label {
            text: page.status
            visible: text.length > 0
            wrapMode: Text.WordWrap
            opacity: 0.7
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }
    }

    Component {
        id: boolEditor
        QQC2.CheckBox {
            text: row.label
            checked: row.value === "true"
            onToggled: page.write(row.key, checked)
            QQC2.ToolTip.text: row.tip
            QQC2.ToolTip.visible: hovered
        }
    }

    Component {
        id: enumEditor
        QQC2.ComboBox {
            model: row.choices
            textRole: "text"
            currentIndex: Math.max(0, row.choices.findIndex(c => c.name === row.value))
            onActivated: index => page.write(row.key, row.choices[index].name)
        }
    }

    Component {
        id: intEditor
        NumberField {
            number: row
            current: parseInt(row.value)
            onChosen: v => page.write(row.key, v)
        }
    }

    // An Automatic switch, with the number below it greyed out while the switch is on.
    Component {
        id: autoEditor
        ColumnLayout {
            QQC2.CheckBox {
                id: auto
                text: row.autoText
                checked: row.autoValue === "true"
                onToggled: page.write(row.autoKey, checked)
            }
            NumberField {
                Layout.leftMargin: Kirigami.Units.gridUnit
                enabled: !auto.checked
                number: row
                current: parseInt(row.value)
                onChosen: v => page.write(row.key, v)
            }
        }
    }

    Component {
        id: stackEditor
        StackEditor {
            entries: row.entries
            // The overview docks its entries on edges; the application grid stacks them in a column.
            beforeText: row.key === "OverviewStack" ? i18n("margin to the edge") : i18n("margin before")
            afterText: row.key === "OverviewStack" ? i18n("to the centre") : i18n("after")
            onEdited: value => page.write(row.key, value)
        }
    }

    Component {
        id: stringEditor
        QQC2.TextField {
            text: row.value
            onEditingFinished: page.write(row.key, text)
        }
    }

    // A colour: a swatch that opens the system colour dialog.
    Component {
        id: colorEditor
        QQC2.Button {
            id: swatch
            property string chosen: row.value
            implicitWidth: Kirigami.Units.gridUnit * 8
            text: chosen
            icon.name: "color-management"
            onClicked: colorDialog.open()
            background: Rectangle {
                color: swatch.chosen
                border.width: 1
                border.color: Kirigami.Theme.textColor
                radius: Kirigami.Units.cornerRadius
                opacity: swatch.enabled ? 1 : 0.5
            }
            contentItem: Text {
                text: swatch.text
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Qt.color(swatch.chosen).hslLightness > 0.5 ? "black" : "white"
            }
            ColorDialog {
                id: colorDialog
                title: i18n("Choose a colour")
                selectedColor: swatch.chosen
                onAccepted: {
                    swatch.chosen = selectedColor.toString().substring(0, 7);
                    page.write(row.key, swatch.chosen);
                }
            }
        }
    }

    // A number with its unit, in a plain box.
    component NumberField: QQC2.SpinBox {
        id: field
        property var number
        property int current: 0
        signal chosen(int value)
        from: number.min
        to: number.max
        value: current
        editable: true
        textFromValue: v => v + number.suffix
        valueFromText: t => parseInt(t)
        onValueModified: chosen(value)
    }
}
