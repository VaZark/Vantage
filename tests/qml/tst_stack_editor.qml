// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../plasmoid/vantage-launcher/contents/ui"

TestCase {
    name: "StackEditor"

    when: windowShown
    width: 600
    height: 300
    visible: true

    StackEditor {
        id: editor
    }

    SignalSpy {
        id: spy
        target: editor
        signalName: "edited"
    }

    function init() {
        editor.entries = [{ name: "Search", text: "Search", before: 0, after: 0 },
                          { name: "Apps", text: "Apps", before: 0, after: 0 }];
        spy.clear();
    }

    function test_moving_an_entry_writes_the_new_order() {
        editor.move(1, 0);
        compare(spy.signalArguments[0][0], "Apps:0:0,Search:0:0");
        editor.move(0, -1);
        compare(spy.count, 1, "nothing to move past the start");
    }

    function test_a_margin_box_keeps_working_after_the_first_step() {
        const box = findChild(editor, "margin-0-before");
        box.forceActiveFocus();
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Up);
        compare(spy.count, 2);
        compare(spy.signalArguments[1][0], "Search:2:0,Apps:0:0");
    }

    function test_a_margin_stays_with_its_entry() {
        editor.setMargin(0, "after", 12);
        editor.move(0, 1);
        compare(spy.signalArguments[1][0], "Apps:0:0,Search:0:12");
    }
}
