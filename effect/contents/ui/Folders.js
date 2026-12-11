// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// List logic of FolderStore, kept apart so it can be tested without KWin.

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
