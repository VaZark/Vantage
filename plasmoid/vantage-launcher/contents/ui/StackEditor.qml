// SPDX-License-Identifier: GPL-2.0-or-later
// A stack setting (OverviewStack: outermost first; GridStack: top to bottom) as a list: move entries
// up and down, and give each a margin before and after it. Texts come from the page, so this file needs no Plasma to be tested.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

GridLayout {
    id: editor

    // [{ name, text, before, after }], as sections-json lists them.
    property var entries: []
    property string beforeText: "before"
    property string afterText: "after"
    signal edited(string value)

    // The values being edited. `entries` is the rows' model, so assigning it rebuilds every row; a
    // margin step must not, or the box in use is destroyed after one step.
    property var current: []
    onEntriesChanged: current = entries.map(e => Object.assign({}, e))

    function format(list) {
        return list.map(e => e.name + ":" + e.before + ":" + e.after).join(",");
    }
    function commit(list) {
        entries = list;
        edited(format(list));
    }
    function move(from, to) {
        if (to < 0 || to >= current.length) {
            return;
        }
        const list = current.slice();
        list.splice(to, 0, list.splice(from, 1)[0]);
        commit(list);
    }
    function setMargin(index, side, value) {
        current[index][side] = value;
        edited(format(current));
    }

    columns: 1

    Repeater {
        model: editor.entries

        RowLayout {
            id: line
            required property int index
            required property var modelData

            QQC2.ToolButton {
                icon.name: "arrow-up"
                enabled: line.index > 0
                onClicked: editor.move(line.index, line.index - 1)
            }
            QQC2.ToolButton {
                icon.name: "arrow-down"
                enabled: line.index < editor.entries.length - 1
                onClicked: editor.move(line.index, line.index + 1)
            }
            QQC2.Label {
                text: line.modelData.text
                Layout.preferredWidth: 150
            }
            Repeater {
                model: ["before", "after"]

                RowLayout {
                    id: margin
                    required property string modelData

                    QQC2.Label {
                        text: margin.modelData === "before" ? editor.beforeText : editor.afterText
                        opacity: 0.7
                    }
                    QQC2.SpinBox {
                        objectName: "margin-" + line.index + "-" + margin.modelData
                        from: 0
                        to: 2000
                        editable: true
                        value: line.modelData[margin.modelData]
                        onValueModified: editor.setMargin(line.index, margin.modelData, value)
                    }
                }
            }
        }
    }
}
