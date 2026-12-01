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
    // The panels, from `apply-dock.sh --inspect`: { id, text }. The dock is applied to the chosen one.
    property var panels: []

    readonly property string presetsCommand: Settings.config(["presets"])
    readonly property string panelsCommand: Settings.script("apply-dock.sh", ["--inspect"])
    readonly property string panelId: panels.length > 0 ? panels[panel.currentIndex].id : ""

    // Without --panel the script takes the panel that holds the Icons-only Task Manager, which is
    // not the panel the user means when there are several (or none has one).
    function dockCommand(mode) {
        return Settings.script("apply-dock.sh", [mode].concat(panelId === "" ? [] : ["--panel", panelId]));
    }

    function readPanels(text) {
        const found = [];
        let current = null;
        for (const line of text.split("\n")) {
            const head = line.match(/^panel (\d+) location=(\w+) thickness=(\d+)/);
            if (head) {
                current = { id: head[1], text: i18n("Panel %1: %2 edge, %3 px", head[1], head[2], head[3]), hasTasks: false };
                found.push(current);
            } else if (current && line.includes("org.kde.plasma.icontasks")) {
                current.hasTasks = true;
            }
        }
        for (const entry of found) {
            if (entry.hasTasks) {
                entry.text += i18n(" (task manager)");
            }
        }
        // The panel with the task manager first: it is what the script would pick on its own.
        panels = found.sort((a, b) => Number(b.hasTasks) - Number(a.hasTasks));
    }

    P5Support.DataSource {
        id: runner
        engine: "executable"
        connectedSources: [page.presetsCommand, page.panelsCommand]
        onNewData: (source, data) => {
            disconnectSource(source);
            const text = (data["stdout"] + data["stderr"]).trim();
            if (source === page.presetsCommand) {
                page.presets = text === "" ? [] : text.split("\n");
            } else if (source === page.panelsCommand) {
                page.readPanels(text);
            } else {
                page.output = text === "" ? i18n("(no output)") : text;
            }
        }
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: panel
            Kirigami.FormData.label: i18n("Panel for the dock:")
            model: page.panels.map(entry => entry.text)
        }

        QQC2.Button {
            icon.name: "dock-bottom"
            text: i18n("Show what applying the dock to this panel changes…")
            onClicked: runner.connectSource(page.dockCommand("--dry-run"))
        }

        QQC2.Button {
            text: i18n("Apply the dock to this panel…")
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
            text: i18n("This edits the chosen panel (%1). A backup is made first (apply-dock.sh --backup).", page.panelId)
        }
        onAccepted: runner.connectSource(page.dockCommand("--backup"))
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
