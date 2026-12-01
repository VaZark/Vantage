// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtTest

import "../../effect/contents/ui/Tints.js" as Tints

// Tint settings are free text; a bare "#" from the colour picker must not break the backdrop.
TestCase {
    name: "Tints"

    readonly property color fallback: "#123456"

    function test_empty_tint_uses_the_fallback() {
        compare(Tints.parse("", fallback), fallback);
        compare(Tints.parse(undefined, fallback), fallback);
    }

    function test_bare_hash_uses_the_fallback() {
        compare(Tints.parse("#", fallback), fallback);
    }

    function test_unreadable_text_uses_the_fallback() {
        compare(Tints.parse("not-a-colour", fallback), fallback);
        compare(Tints.parse("#12", fallback), fallback);
    }

    function test_valid_tints_are_used() {
        compare(Tints.parse("#ff0000", fallback), Qt.color("#ff0000"));
        compare(Tints.parse("red", fallback), Qt.color("red"));
    }
}
