// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui/Transitions.js" as Spec
import "../../effect/contents/ui/constants.js" as Constants

// Transition maths: what each style does to each overview element.
TestCase {
    name: "Transitions"

    readonly property var styles: Constants.Transition
    readonly property var elements: ["backdrop", "content", "windows", "strip", "dots", "search", "dock", "grid"]

    function test_progress_is_clamped_to_zero_and_one() {
        compare(Spec.clamp01(-0.5), 0);
        compare(Spec.clamp01(1.7), 1);
        compare(Spec.clamp01(0.25), 0.25);
    }

    function test_every_style_fades_in_from_nothing_to_everything() {
        for (let style = 0; style <= 5; ++style) {
            for (const el of elements) {
                const closed = Spec.opacity(style, el, 0, true);
                const open = Spec.opacity(style, el, 1, true);
                verify(closed >= 0 && closed <= 1, "style " + style + " " + el);
                compare(open, 1, "style " + style + " " + el + " is fully visible when open");
            }
        }
    }

    function test_none_style_never_animates() {
        for (const el of elements) {
            compare(Spec.opacity(styles.None, el, 0, false), 1, el);
            compare(Spec.scale(styles.None, el, 0, false), 1, el);
            compare(Spec.slideAmount(styles.None, el, 0, false, 500), 0, el);
        }
    }

    function test_gnome_dock_slides_in_by_its_distance() {
        compare(Spec.slideAmount(styles.Gnome, "dock", 0, false, 100), 100);
        compare(Spec.slideAmount(styles.Gnome, "dock", 1, false, 100), 0);
        fuzzyCompare(Spec.slideAmount(styles.Gnome, "dock", 0.5, false, 100), 50, 0.001);
    }

    function test_stagger_delays_the_search_bar() {
        // GNOME: search waits 20 % of the transition when staggered, not otherwise.
        compare(Spec.opacity(styles.Gnome, "search", 0.2, true), 0);
        verify(Spec.opacity(styles.Gnome, "search", 0.2, false) > 0);
        compare(Spec.opacity(styles.Gnome, "search", 1, true), 1);
    }

    function test_overshoot_is_clamped() {
        compare(Spec.opacity(styles.Gnome, "dock", 1.3, true), 1);
        compare(Spec.scale(styles.Cosmic, "windows", 1.3, false), 1);
    }

    function test_cosmic_windows_scale_up_to_full_size() {
        compare(Spec.scale(styles.Cosmic, "windows", 0, false), 0.94);
        compare(Spec.scale(styles.Cosmic, "windows", 1, false), 1);
    }

    function test_edge_offsets_push_away_from_the_edge() {
        const P = Constants.Placement;
        compare(Spec.offsetY(P.Top, 10), -10);
        compare(Spec.offsetY(P.Bottom, 10), 10);
        compare(Spec.offsetX(P.Left, 10), -10);
        compare(Spec.offsetX(P.Right, 10), 10);
        compare(Spec.offsetX(P.Top, 10), 0);
        compare(Spec.offsetY(P.Left, 10), 0);
    }

    function test_easing_names_map_and_default_to_out_cubic() {
        compare(Spec.easingType(Constants.TransitionEasing.Linear, Easing), Easing.Linear);
        compare(Spec.easingType(Constants.TransitionEasing.OutBack, Easing), Easing.OutBack);
        compare(Spec.easingType(999, Easing), Easing.OutCubic);
    }
}
