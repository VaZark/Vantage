// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui/Pins.js" as Pins

// The dock's pin list: an unpinned app must stay out, whatever spelling Kicker or the file uses.
TestCase {
    name: "Pins"

    function test_prefix_and_case_are_ignored() {
        compare(Pins.indexOf(["org.kde.Dolphin.desktop"], "applications:org.kde.dolphin.desktop"), 0);
    }

    function test_adding_twice_keeps_one() {
        const once = Pins.added([], "applications:firefox.desktop");
        compare(JSON.stringify(Pins.added(once, "firefox.desktop")), JSON.stringify(["firefox.desktop"]));
    }

    function test_removing_leaves_the_others_in_order() {
        const next = Pins.removed(["a.desktop", "b.desktop", "c.desktop"], "applications:B.desktop");
        compare(JSON.stringify(next), JSON.stringify(["a.desktop", "c.desktop"]));
    }

    function test_removing_an_unknown_app_changes_nothing() {
        compare(JSON.stringify(Pins.removed(["a.desktop"], "x.desktop")), JSON.stringify(["a.desktop"]));
    }

    function test_move_to_a_slot() {
        compare(JSON.stringify(Pins.moved(["a", "b", "c"], 0, 2)), JSON.stringify(["b", "c", "a"]));
        compare(JSON.stringify(Pins.moved(["a", "b", "c"], 2, 0)), JSON.stringify(["c", "a", "b"]));
        compare(JSON.stringify(Pins.moved(["a", "b"], 0, 5)), JSON.stringify(["a", "b"]));
    }
}
