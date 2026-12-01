/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

.pragma library

// Config tints are free text (a colour picker can leave a bare "#" behind). Qt.color() throws on
// anything it cannot read, which breaks the whole binding, so every tint goes through here.
function parse(text, fallback) {
    if (!text) {
        return fallback;
    }
    try {
        return Qt.color(text);
    } catch (e) {
        return fallback;
    }
}
