// SPDX-License-Identifier: GPL-2.0-or-later
// Whole-configuration actions that are not one setting: reset everything (optionally to a preset)
// and apply the overview dock's look to the real panel. Both run the same scripts as the command line.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support
import "Settings.js" as Settings

KCM.SimpleKCM {
    id: page

    property string output: ""
    property var presets: []

    readonly property string presetsCommand: Settings.config(["presets"])
    readonly property string dockPreview: Settings.script("apply-dock.sh", ["--dry-run"])
    readonly property string dockApply: Settings.script("apply-dock.sh", ["--backup"])

    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: [page.presetsCommand]
        onNewData: (source, data) => {
            disconnectSource(source);
            const text = (data["stdout"] + data["stderr"]).trim();
            if (source === page.presetsCommand) {
                page.presets = text === "" ? [] : text.split("\n");
            } else {
                page.output = text === "" ? i18n("(no output)") : text;
            }
        }
    }

    Kirigami.FormLayout {
        QQC2.Button {
            Kirigami.FormData.label: i18n("Dock:")
            icon.name: "dock-bottom"
            text: i18n("Show what applying the dock to the panel changes…")
            onClicked: runner.connectSource(page.dockPreview)
        }

        QQC2.Button {
            text: i18n("Apply the dock to the panel…")
            icon.name: "dialog-ok-apply"
            onClicked: dockConfirm.open()
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.ComboBox {
            id: preset
            Kirigami.FormData.label: i18n("Start from:")
            model: [i18n("Defaults")].concat(page.presets)
        }

        QQC2.Button {
            icon.name: "edit-reset"
            text: i18n("Reset all settings…")
            onClicked: resetConfirm.open()
        }

        QQC2.TextArea {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 30
            Layout.preferredHeight: Kirigami.Units.gridUnit * 10
            readOnly: true
            visible: page.output !== ""
            text: page.output
            font.family: "monospace"
            wrapMode: TextEdit.NoWrap
        }
    }

    QQC2.Dialog {
        id: dockConfirm
        title: i18n("Change the real Plasma panel?")
        modal: true
        anchors.centerIn: parent
        standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel
        QQC2.Label {
            text: i18n("This edits your panel. A backup is made first (apply-dock.sh --backup).")
        }
        onAccepted: runner.connectSource(page.dockApply)
    }

    QQC2.Dialog {
        id: resetConfirm
        title: i18n("Reset every Vantage option?")
        modal: true
        anchors.centerIn: parent
        standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel
        QQC2.Label {
            text: i18n("All options return to their defaults. The current values are saved first\n"
                + "(~/.local/state/vantage/reset-backup-*.conf, restore with scripts/apply-preset.sh --file).")
        }
        onAccepted: runner.connectSource(Settings.config(preset.currentIndex === 0 ? ["reset-all"] : ["reset-all", preset.currentText]))
    }
}
