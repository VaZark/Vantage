// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui/Folders.js" as Folders
import "../../effect/contents/ui/Pins.js" as Pins

// Folder order and which pinned apps the grid leaves out.
TestCase {
    name: "Folders"

    function test_reordering_keeps_hidden_members() {
        const next = Folders.reordered(["a", "pinned", "b", "c"], ["a", "b", "c"], "c", "a", false);
        compare(JSON.stringify(next), JSON.stringify(["c", "a", "pinned", "b"]));
    }

    function test_hidden_first_member_stays_first() {
        const next = Folders.reordered(["pinned", "a", "b"], ["a", "b"], "a", "b", true);
        compare(JSON.stringify(next), JSON.stringify(["pinned", "b", "a"]));
    }

    function config(grid, overview) {
        return { GridHidePinned: true, ShowFavorites: true, ShowGridDock: grid, ShowOverviewDock: overview };
    }

    function test_pinned_hidden_with_only_the_overview_dock() {
        verify(Pins.hiddenFromGrid(config(false, true), ""));
    }

    function test_pinned_shown_without_any_dock_or_in_a_search() {
        verify(!Pins.hiddenFromGrid(config(false, false), ""));
        verify(!Pins.hiddenFromGrid(config(true, true), "fire"));
    }
}
