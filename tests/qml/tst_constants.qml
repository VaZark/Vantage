// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui/constants.js" as Constants

// Helpers in constants.js.
TestCase {
    name: "Constants"

    function test_strip_scale_automatic_and_explicit() {
        compare(Constants.stripScale(-1, false, false), 13, "plain window grid");
        compare(Constants.stripScale(-1, true, false), 0, "boxes hide the strip");
        compare(Constants.stripScale(-1, true, true), 6, "small strip above the boxes");
        compare(Constants.stripScale(20, true, false), 20, "an explicit size wins");
        compare(Constants.stripScale(0, false, false), 0, "0 hides it");
    }

    function test_wallpaper_url() {
        compare(Constants.wallpaperUrl(""), "");
        compare(Constants.wallpaperUrl(undefined), "");
        compare(Constants.wallpaperUrl("  "), "");
        compare(Constants.wallpaperUrl("/home/me/a b.png"), "file:///home/me/a%20b.png");
        compare(Constants.wallpaperUrl("file:///x.png"), "file:///x.png");
    }

    function test_on_edge_assigns_panels_to_halves() {
        const screen = { x: 0, y: 0, width: 1920, height: 1080 };
        const top = { x: 0, y: 0, width: 1920, height: 30 };
        const bottom = { x: 0, y: 1040, width: 1920, height: 40 };
        const left = { x: 0, y: 0, width: 40, height: 1080 };
        const right = { x: 1880, y: 0, width: 40, height: 1080 };
        verify(Constants.onEdge(top, screen, Constants.DockEdge.Top));
        verify(!Constants.onEdge(top, screen, Constants.DockEdge.Bottom));
        verify(Constants.onEdge(bottom, screen, Constants.DockEdge.Bottom));
        verify(Constants.onEdge(left, screen, Constants.DockEdge.Left));
        verify(Constants.onEdge(right, screen, Constants.DockEdge.Right));
        verify(!Constants.onEdge(right, screen, Constants.DockEdge.Left));
    }

    function test_enum_values_are_dense_from_zero() {
        for (const name of ["Layout", "Placement", "DockEdge", "GridAnimation", "DockOverflow", "GridBackground"]) {
            const values = Object.values(Constants[name]).sort((a, b) => a - b);
            for (let i = 0; i < values.length; ++i) {
                compare(values[i], i, name);
            }
        }
    }

    function panel(x, y, w, h, order) {
        return { x: x, y: y, width: w, height: h, stackingOrder: order };
    }

    function test_a_panel_under_an_identical_one_is_covered() {
        compare(Constants.coveredPanels([panel(0, 0, 1920, 28, 1), panel(0, 0, 1920, 28, 2)]), [0]);
        compare(Constants.coveredPanels([panel(0, 0, 1920, 28, 5), panel(0, 0, 1920, 28, 2)]), [1]);
    }

    function test_panels_side_by_side_or_stacked_are_all_kept() {
        compare(Constants.coveredPanels([panel(0, 0, 1920, 28, 1), panel(0, 28, 1920, 48, 2)]), []);
        compare(Constants.coveredPanels([panel(0, 0, 60, 1080, 1), panel(60, 0, 60, 1080, 2)]), []);
        compare(Constants.coveredPanels([panel(0, 0, 1920, 28, 1)]), []);
    }

    function test_a_small_panel_inside_a_big_one_is_covered_only_when_the_big_one_is_above() {
        compare(Constants.coveredPanels([panel(0, 0, 1920, 48, 1), panel(800, 0, 300, 48, 2)]), []);
        compare(Constants.coveredPanels([panel(0, 0, 1920, 48, 2), panel(800, 0, 300, 48, 1)]), [1]);
    }

    function test_auto_panel_edge_follows_a_lone_panel_and_otherwise_means_top() {
        const screen = { x: 0, y: 0, width: 1920, height: 1080 };
        const left = { x: 0, y: 0, width: 28, height: 1080 };
        const top = { x: 0, y: 0, width: 1920, height: 28 };
        const auto = Constants.PanelEdge.Auto;
        verify(Constants.keepPanel(left, screen, auto, 1), "the only panel is kept wherever it is");
        verify(!Constants.keepPanel(left, screen, auto, 2), "with several panels Auto means the top edge");
        verify(Constants.keepPanel(top, screen, auto, 2));
        verify(Constants.keepPanel(left, screen, Constants.PanelEdge.Left, 2), "an explicit edge wins");
        verify(!Constants.keepPanel(top, screen, Constants.PanelEdge.Left, 1), "an explicit edge is not overridden by a lone panel");
    }
}
