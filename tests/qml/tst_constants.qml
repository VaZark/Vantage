// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui/constants.js" as Constants

// Helpers in constants.js.
TestCase {
    name: "Constants"

    function test_strip_scale_automatic_and_explicit() {
        compare(Constants.stripScale(-1, false), 13, "plain window grid");
        compare(Constants.stripScale(-1, true), 6, "the boxes only shrink the strip, they never hide it");
        compare(Constants.stripScale(20, true), 20, "an explicit size wins");
        compare(Constants.stripScale(0, false), 0, "0 hides it");
    }

    function test_auto_icon_size_stays_near_the_design_size() {
        compare(Constants.autoIconScale(1), 1, "a 96 dpi display gets the design size");
        compare(Constants.autoIconScale(1.64), 1.15, "a dense laptop panel is capped");
        compare(Constants.autoIconScale(0.4), 0.85, "a huge low-density screen is not shrunk further");
        compare(Math.round(Constants.GridIconDesign * Constants.autoIconScale(1.64)), 110);
    }

    function test_display_scale_from_the_reported_density() {
        fuzzyCompare(Constants.displayScale(96 / 25.4, 1), 1, 0.001);
        fuzzyCompare(Constants.displayScale(2 * 96 / 25.4, 2), 1, 0.001, "the output scale is divided out");
        compare(Constants.displayScale(0, 1), 1, "an unknown size counts as 96 dpi");
    }

    function test_dots_band_hugs_the_overview() {
        const P = Constants.Placement;
        const box = { x: 100, y: 80, width: 800, height: 400 };
        compare(Constants.dotsBand(P.Top, box, 20, 0), { x: 100, y: 60, width: 800, height: 20 });
        compare(Constants.dotsBand(P.Bottom, box, 20, 0), { x: 100, y: 480, width: 800, height: 20 });
        compare(Constants.dotsBand(P.Left, box, 20, 0), { x: 80, y: 80, width: 20, height: 400 });
        compare(Constants.dotsBand(P.Right, box, 20, 0), { x: 900, y: 80, width: 20, height: 400 });
    }

    function test_auto_positions_follow_the_workspace_orientation() {
        const P = Constants.Placement;
        const c = { WorkspaceOrientation: 0, ThumbnailsPosition: 0, SearchPosition: 0, DotsPosition: 0 };
        compare(Constants.overviewEdges(c), [P.Top, P.Top, P.Top]);
        c.WorkspaceOrientation = Constants.WorkspaceOrientation.Vertical;
        compare(Constants.overviewEdges(c), [P.Left, P.Top, P.Left], "search has no Auto");
        c.ThumbnailsPosition = Constants.ElementPosition.Right;
        compare(Constants.stripEdge(c), P.Right);
    }

    function test_stack_text_always_gives_a_usable_layout() {
        const E = Constants.OverviewElement;
        compare(Constants.parseStack("Dots:0:0,Search:4:8,Thumbnails:0:0", E).order, [2, 1, 0]);
        compare(Constants.parseStack("Search:4:8", E).margins[1], { before: 4, after: 8 });
        compare(Constants.parseStack("Search,Search:9:9,Nope:1:1, Thumbnails : x : -3", E).order, [1, 0, 2]);
        compare(Constants.parseStack("Search:x:-3", E).margins[1], { before: 0, after: 0 });
        compare(Constants.parseStack("", E).order, [0, 1, 2]);
    }

    function test_an_element_missing_from_a_saved_stack_takes_its_default_place() {
        compare(Constants.parseStack("Thumbnails,Search", Constants.OverviewElement).order, [0, 1, 2]);
        compare(Constants.parseStack("Search", Constants.GridElement).order, [0, 1, 2]);
    }

    function test_the_first_element_owns_the_corner() {
        const P = Constants.Placement, edges = [P.Left, P.Top, P.Top];
        const strip = Constants.border([0, 1, 2], edges, [100, 50, 0], 800, 600);
        compare(strip.rects[0], { x: 0, y: 0, width: 100, height: 600 });
        compare(strip.rects[1], { x: 100, y: 0, width: 700, height: 50 });
        compare(strip.rest, { x: 100, y: 50, width: 700, height: 550 });
        const search = Constants.border([1, 0, 2], edges, [100, 50, 0], 800, 600);
        compare(search.rects[1], { x: 0, y: 0, width: 800, height: 50 });
        compare(search.rects[0], { x: 0, y: 50, width: 100, height: 550 });
    }

    function test_every_edge_and_a_shared_one_with_margins() {
        const P = Constants.Placement;
        const m = [{ before: 5, after: 10 }, { before: 0, after: 0 }, { before: 2, after: 1 }];
        const placed = Constants.border([0, 1, 2], [P.Bottom, P.Right, P.Bottom], [100, 40, 20], 800, 600, m);
        compare(placed.rects[0], { x: 0, y: 495, width: 800, height: 100 });
        compare(placed.rects[1], { x: 760, y: 0, width: 40, height: 485 });
        compare(placed.rects[2], { x: 0, y: 463, width: 760, height: 20 });
        compare(placed.rest, { x: 0, y: 0, width: 760, height: 462 });
    }

    function test_a_hidden_element_takes_no_room_or_margin() {
        const m = [{ before: 5, after: 10 }, { before: 0, after: 0 }, { before: 0, after: 0 }];
        compare(Constants.border([0, 1, 2], [0, 0, 0], [0, 0, 0], 800, 600, m).rest, { x: 0, y: 0, width: 800, height: 600 });
    }

    function test_centred_stays_on_the_screens_middle_beside_a_side_band() {
        const P = Constants.Placement;
        compare(Constants.centred({ x: 100, y: 0, width: 700, height: 50 }, P.Top, 800, 600), { x: 100, y: 0, width: 600, height: 50 });
        compare(Constants.centred({ x: 0, y: 60, width: 40, height: 540 }, P.Left, 800, 600), { x: 0, y: 60, width: 40, height: 480 });
        compare(Constants.centred({ x: 500, y: 0, width: 300, height: 50 }, P.Top, 800, 600).width, 300, "no room: left alone");
    }

    function test_next_on_edge_skips_hidden_and_other_edges() {
        compare(Constants.nextOnEdge([0, 1, 2], [0, 2, 0], [1, 1, 1], 0), 2);
        compare(Constants.nextOnEdge([0, 1, 2], [0, 0, 0], [1, 0, 1], 0), 2);
        compare(Constants.nextOnEdge([0, 1, 2], [0, 0, 0], [1, 1, 1], 2), -1);
    }

    function test_the_grid_stack_piles_from_both_ends_with_margins() {
        const m = [{ before: 5, after: 10 }, { before: 2, after: 1 }, { before: 3, after: 4 }];
        const r = Constants.stack(true, [0, 1, 2], [100, 0, 40], Constants.GridElement.Apps, 800, 600, m);
        compare(r[0].y, 5);
        compare(r[1], { x: 0, y: 117, width: 800, height: 435 });
        compare(r[2].y, 556, "its after margin from the end");
        compare(Constants.sideOf(true, [2, 1], 2, 1), Constants.Placement.Top);
    }

    function test_the_search_bar_keeps_its_gaps_in_its_band() {
        // Band = field + 2 units: 1.5 above the field, 0.5 below it.
        const band = { x: 0, y: 100, width: 1000, height: 90 };
        compare(Constants.searchRect(true, band, 400, 50, 30), { x: 300, y: 130, width: 400, height: 50 });
        compare(Constants.searchRect(false, band, 400, 50, 30), { x: 0, y: 120, width: 400, height: 50 });
    }

    function test_the_dots_keep_their_margin_from_the_box() {
        const box = { x: 100, y: 80, width: 800, height: 400 };
        compare(Constants.dotsBand(Constants.Placement.Top, box, 20, 5).y, 55);
        compare(Constants.dotsBand(Constants.Placement.Right, box, 20, 5).x, 905);
    }

    function test_the_box_keeps_the_size_it_has_alone() {
        const room = { x: 0, y: 0, width: 2000, height: 1000 };
        const fit = area => Constants.fitBox(room, area, 2, 0.8);
        compare(fit(room), { x: 200, y: 100, width: 1600, height: 800 });
        compare(fit({ x: 0, y: 50, width: 2000, height: 950 }), { x: 200, y: 100, width: 1600, height: 800 }, "fits: stays centred");
        compare(fit({ x: 0, y: 180, width: 2000, height: 820 }), { x: 200, y: 180, width: 1600, height: 800 }, "moves aside");
        compare(fit({ x: 0, y: 0, width: 2000, height: 820 }).y, 20, "and up, away from what is below");
        compare(fit({ x: 0, y: 250, width: 2000, height: 750 }), { x: 250, y: 250, width: 1500, height: 750 }, "shrinks by the rest");
    }

    function test_a_width_limited_box_stays_centred() {
        const room = { x: 0, y: 0, width: 1000, height: 1000 };
        compare(Constants.fitBox(room, { x: 0, y: 100, width: 1000, height: 900 }, 2, 0.8), { x: 100, y: 300, width: 800, height: 400 });
    }

    function test_the_automatic_box_fills_what_is_left() {
        const fill = (area, vertical) => Constants.fillBox(area, 2, vertical, 20, 10);
        const all = fill({ x: 0, y: 0, width: 2000, height: 800 }, false);
        compare([all.width, all.height, all.x, all.y], [1560, 780, 220, 10]);
        verify(fill({ x: 0, y: 0, width: 2000, height: 900 }, false).height > all.height, "freed space is used");
        const beside = fill({ x: 300, y: 0, width: 1700, height: 800 }, false);
        compare(beside.x + beside.width / 2, 1150, "centred in what is left, not on the screen");
        verify(beside.x >= 300 && beside.x + beside.width <= 2000);
    }

    function test_the_automatic_box_leaves_its_neighbours_in_view() {
        // Where the next box starts, as WorkspaceBoxes draws it: one step on, scaled about its centre.
        const next = (start, size) => start + size + 20 + size * (1 - Constants.WorkspaceBox.NeighbourScale) / 2;
        const wide = Constants.fillBox({ x: 0, y: 0, width: 1000, height: 2000 }, 2, false, 20, 10);
        verify(next(wide.x, wide.width) < 1000);
        const tall = Constants.fillBox({ x: 0, y: 0, width: 2000, height: 600 }, 2, true, 20, 10);
        verify(next(tall.y, tall.height) < 600);
    }

    function test_space_next_to_the_dots_is_not_counted_twice() {
        const gaps = (order, edges, shown) => Constants.searchGaps(order, edges, shown, 20, 8);
        const top = [0, 0, 0], bottom = [1, 1, 1];
        compare(gaps([0, 1, 2], top, [1, 1, 1]), { above: 30, below: -8 });
        compare(gaps([0, 2, 1], top, [1, 1, 1]), { above: -8, below: 10 });
        compare(gaps([0, 1, 2], bottom, [1, 1, 1]), { above: -8, below: 10 }, "inwards is up there");
        compare(gaps([0, 1, 2], top, [1, 1, 0]), { above: 30, below: 10 }, "hidden dots leave the bar its room");
        compare(gaps([0, 1, 2], [0, 0, 1], [1, 1, 1]), { above: 30, below: 10 }, "dots elsewhere");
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
        for (const name of ["WorkspaceOrientation", "ElementPosition", "SearchPosition", "OverviewElement", "GridElement",
                "Placement", "DockEdge", "GridAnimation", "DockOverflow", "GridBackground"]) {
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
