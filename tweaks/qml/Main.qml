// SPDX-License-Identifier: GPL-2.0-or-later
// Vantage Settings: settings in the way Plasma's own settings are laid out. Columns open to the
// right as you go deeper (the parts of a section, then the settings), the sections are the
// drawer on the left. Everything is generated from the settings schema
// (bridge.sections()); a change is written at once and KWin is told to reload.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: root

    property var sections: []
    property string status: ""
    property string selectedSection: ""
    property int selectedBlock: 0

    title: "Vantage Settings"
    minimumWidth: Kirigami.Units.gridUnit * 18
    minimumHeight: Kirigami.Units.gridUnit * 20
    width: Kirigami.Units.gridUnit * 56
    height: Kirigami.Units.gridUnit * 36

    function reload() {
        sections = JSON.parse(bridge.sections())
    }
    // Writes one setting. The page keeps its own state, so the window is not rebuilt (that would
    // lose the scroll position and the focus); only Reset and Import reload everything.
    function write(key, value) {
        const err = bridge.setValue(key, String(value))
        status = err === "" ? "Saved. KWin reloaded." : "Error: " + err
    }
    // Shows `page` as the column at `depth` (1 = the sections are column 0), replacing whatever
    // was there without going back through the sections first.
    function showAt(depth, component, props) {
        // Keep the first `depth` pages, put the new one after them.
        if (depth === 0) {
            pageStack.clear()
        }
        while (pageStack.depth > depth) {
            pageStack.pop()
        }
        pageStack.push(component, props)
    }
    function openSection(section) {
        selectedSection = section.name
        if (section.blocks.length > 1) {
            showAt(0, blocksComponent, { section: section })
            // Wide: the first part is already open, like the first entry of Plasma's settings.
            if (wideScreen) {
                openBlock(section, 0)
            }
        } else {
            showAt(0, formComponent, { title: section.name, rows: section.blocks[0].rows })
        }
        if (!wideScreen) {
            globalDrawer.drawerOpen = false
        }
    }
    function openBlock(section, index) {
        const block = section.blocks[index]
        selectedBlock = index
        showAt(1, formComponent, { title: block.title === "" ? "General" : block.title, rows: block.rows })
    }
    // drawerOpen was bound to wideScreen, but closing the drawer by hand (or by choosing a
    // section) replaces that binding, so it is set again whenever the window changes class.
    onWideScreenChanged: {
        globalDrawer.drawerOpen = wideScreen
        const current = sections.find(sec => sec.name === selectedSection)
        if (current) {
            openSection(current)   // rebuild the columns for the new width
        }
    }
    Component.onCompleted: {
        reload()
        if (sections.length > 0) {
            openSection(sections[0])   // the first entry is open from the start
        }
    }

    // The sections are the drawer, as in Plasma's settings: a side bar next to the pages when the
    // window is wide, a hamburger drawer when it is narrow. The window-wide actions sit below.
    globalDrawer: Kirigami.GlobalDrawer {
        id: globalDrawer
        title: "Vantage"
        titleIcon: "preferences-desktop-effects"
        collapsible: false
        modal: !root.wideScreen
        handleVisible: !root.wideScreen
        drawerOpen: true
        width: Kirigami.Units.gridUnit * 14

        ListView {
            id: sectionList
            Layout.fillWidth: true
            Layout.preferredHeight: contentHeight
            interactive: false
            model: root.sections
            delegate: QQC2.ItemDelegate {
                required property var modelData
                width: ListView.view.width
                text: modelData.name
                icon.name: modelData.icon
                highlighted: root.selectedSection === modelData.name
                onClicked: root.openSection(modelData)
            }
        }
        Kirigami.Separator { Layout.fillWidth: true }
        QQC2.ItemDelegate {
            Layout.fillWidth: true
            text: "Apply dock to the panel…"
            icon.name: "dock-bottom"
            onClicked: { dockText.text = bridge.dockDryRun(); dockDialog.open() }
        }
        QQC2.ItemDelegate {
            Layout.fillWidth: true
            text: "Let Vantage own Super…"
            icon.name: "preferences-desktop-keyboard-shortcut"
            onClicked: { superDialog.action = "take"; superDialog.open() }
        }
        QQC2.ItemDelegate {
            Layout.fillWidth: true
            text: "Give Super back…"
            icon.name: "edit-undo"
            onClicked: { superDialog.action = "restore"; superDialog.open() }
        }
        QQC2.ItemDelegate {
            Layout.fillWidth: true
            text: "Reset all settings…"
            icon.name: "edit-reset"
            onClicked: resetAllDialog.open()
        }
        Item { Layout.fillHeight: true }
        QQC2.Label {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.largeSpacing
            text: root.status
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: text.length > 0
        }
    }

    // Columns side by side when there is room; on a narrow window one column at a time with a back button.
    pageStack.columnView.columnResizeMode: root.wideScreen ? Kirigami.ColumnView.DynamicColumns : Kirigami.ColumnView.SingleColumn
    pageStack.defaultColumnWidth: Kirigami.Units.gridUnit * 14
    // A back button in the toolbar whenever a page is open on top of the parts list (narrow window).
    pageStack.globalToolBar.style: Kirigami.ApplicationHeaders.ToolBar
    pageStack.globalToolBar.showNavigationButtons: Kirigami.ApplicationHeaders.ShowBackButton

    // The parts of a section, when it has several (a list that opens the settings of the part).
    Component {
        id: blocksComponent
        Kirigami.ScrollablePage {
            id: blocksPage
            property var section
            readonly property string sectionName: section.name
            title: section.name
            ListView {
                model: blocksPage.section.blocks
                delegate: QQC2.ItemDelegate {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    text: modelData.title === "" ? "General" : modelData.title
                    highlighted: pageStack.depth > 1 && root.selectedBlock === index
                    onClicked: root.openBlock(blocksPage.section, index)
                }
            }
        }
    }

    // The settings themselves.
    Component {
        id: formComponent
        Kirigami.ScrollablePage {
            id: formPage
            property var rows: []
            // fillWidth takes the view width minus ONE column; with two lists before it the page
            // overflowed and the sections scrolled out of view. The view reserves the other column.
            Kirigami.ColumnView.fillWidth: true
            Kirigami.FormLayout {
                Repeater {
                    model: formPage.rows
                    delegate: Loader {
                        required property var modelData
                        Kirigami.FormData.label: modelData.kind === "plain" && modelData.type === "Bool" ? "" : modelData.label + ":"
                        Kirigami.FormData.labelAlignment: modelData.kind === "auto" ? Qt.AlignTop : Qt.AlignVCenter
                        property var row: modelData
                        sourceComponent: modelData.kind === "auto" ? autoEditor
                            : modelData.type === "Bool" ? boolEditor
                            : modelData.type === "Enum" ? enumEditor
                            : modelData.type === "Int" ? intEditor
                            : modelData.type === "Color" ? colorEditor : stringEditor
                    }
                }
            }
        }
    }

    Component {
        id: boolEditor
        QQC2.CheckBox {
            text: row.label
            checked: row.value === "true"
            onToggled: root.write(row.key, checked)
            QQC2.ToolTip.text: row.tip
            QQC2.ToolTip.visible: hovered
        }
    }
    Component {
        id: enumEditor
        QQC2.ComboBox {
            model: row.choices
            textRole: "text"
            currentIndex: { for (var i = 0; i < row.choices.length; ++i) if (row.choices[i].name === row.value) return i; return 0 }
            onActivated: index => root.write(row.key, row.choices[index].name)
        }
    }
    Component {
        id: intEditor
        NumberField { number: row; current: parseInt(row.value); onChosen: v => root.write(row.key, v) }
    }
    // An Automatic switch on one line, the number below it, greyed out while the switch is on.
    Component {
        id: autoEditor
        ColumnLayout {
            QQC2.CheckBox {
                id: auto
                text: row.autoText
                checked: row.autoValue === "true"
                onToggled: root.write(row.autoKey, checked)
            }
            NumberField {
                Layout.leftMargin: Kirigami.Units.gridUnit
                enabled: !auto.checked
                number: row
                current: parseInt(row.value)
                onChosen: v => root.write(row.key, v)
            }
        }
    }
    Component {
        id: stringEditor
        QQC2.TextField {
            text: row.value
            onEditingFinished: root.write(row.key, text)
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
                title: "Choose a colour"
                selectedColor: swatch.chosen
                onAccepted: { swatch.chosen = selectedColor.toString().substring(0, 7); root.write(row.key, swatch.chosen) }
            }
        }
    }


    // A number with its unit; a plain box, no words in it.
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
        onAccepted: { const err = bridge.resetAll(); root.status = err === "" ? "All settings reset." : "Error: " + err; root.reload(); root.openSection(root.sections[0]) }
    }
    QQC2.Dialog {
        id: superDialog
        property string action: "take"
        title: action === "take" ? "Let Vantage own the Super key?" : "Give Super back to the Plasma launcher?"
        modal: true
        anchors.centerIn: parent
        standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel
        QQC2.Label { text: "This changes your global shortcut bindings (reversible)." }
        onAccepted: root.status = bridge.superKey(action)
    }
}
