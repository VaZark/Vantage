// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// List logic of PinStore (the dock's pinned apps), kept apart so it can be tested without KWin.
// Every function returns a new array; ids are compared without "applications:" and ignoring case.

function bare(id) {
    return String(id).replace(/^applications:/, "");
}

function indexOf(pins, id) {
    const wanted = bare(id).toLowerCase();
    return pins.findIndex(p => p.toLowerCase() === wanted);
}

function added(pins, id) {
    return indexOf(pins, id) >= 0 ? pins : pins.concat([bare(id)]);
}

function removed(pins, id) {
    const at = indexOf(pins, id);
    return at < 0 ? pins : pins.filter((p, i) => i !== at);
}

function moved(pins, from, to) {
    if (from === to || from < 0 || to < 0 || from >= pins.length || to >= pins.length) {
        return pins;
    }
    const next = pins.slice();
    next.splice(to, 0, next.splice(from, 1)[0]);
    return next;
}

// GridHidePinned applies while some dock (the grid's or the overview's) offers the pinned apps,
// and never to search results (a search must find every app).
function hiddenFromGrid(config, query) {
    return config.GridHidePinned && config.ShowFavorites && (config.ShowGridDock || config.ShowOverviewDock)
        && query.trim().length === 0;
}
