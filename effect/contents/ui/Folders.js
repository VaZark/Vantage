// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// List logic of FolderStore, kept apart so it can be tested without KWin.

function bare(id) {
    return String(id).replace(/^applications:/, "");
}

function same(a, b) {
    return bare(a).toLowerCase() === bare(b).toLowerCase();
}

// Copy of the folders without the app; folders left with fewer than two apps dissolve,
// except `keep` (a folder about to receive an app).
function without(list, appId, keep) {
    return list.map(f => Object.assign({}, f, { apps: f.apps.filter(a => !same(a, appId)) }))
               .filter(f => f.apps.length > 1 || f.id === keep);
}

// The folders after `appId` was dropped inside `folderId`, before or after `targetId` (last
// without one). It leaves any other folder, and this one keeps its own order from now on.
function placed(list, folderId, shown, appId, targetId, after) {
    return without(list, appId, folderId).map(f => f.id === folderId ? Object.assign({}, f, {
        apps: reordered(f.apps.map(bare), shown.map(bare), bare(appId), bare(targetId), after),
        custom: true
    }) : f);
}

// A folder's members after `appId` was dropped before or after `targetId`. `shown` is what the
// open folder lists; members missing from it (pinned and hidden, or not installed) keep their
// place behind the member they followed, so reordering never removes them.
function reordered(members, shown, appId, targetId, after) {
    const same = (a, b) => a.toLowerCase() === b.toLowerCase();
    const has = (list, id) => list.some(a => same(a, id));
    const next = shown.filter(a => !same(a, appId));
    const at = next.findIndex(a => same(a, targetId));
    next.splice(at < 0 ? next.length : at + (after ? 1 : 0), 0, appId);
    members.forEach((member, i) => {
        if (!has(next, member)) {
            const previous = i > 0 ? next.findIndex(a => same(a, members[i - 1])) : -1;
            next.splice(previous + 1, 0, member);
        }
    });
    return next;
}
