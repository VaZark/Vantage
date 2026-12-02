/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Structure adapted from KWin's Cube effect constants.js (Vlad Zahorodnii).
*/

.pragma library

// Each object mirrors the enum of the same name in config/main.xml.
// Values are the zero-based index of the <choice>, in file order.
const Layout = { Gnome: 0, Cosmic: 1, Side: 2 };
const Placement = { Top: 0, Bottom: 1, Left: 2, Right: 3 };
const DockOverflow = { Shrink: 0, Scroll: 1 };
const DockFavoritesSource = { Auto: 0, Favorites: 1, Panel: 2 };
const GridBackground = { Blur: 0, Solid: 1 };
const WorkspaceBackground = { Wallpaper: 0, Flat: 1, None: 2 };
const WorkspaceThumbnailLabels = { None: 0, Number: 1, Name: 2 };
// Gnome and Cosmic are appended after the original four so stored indices keep their meaning.
const Transition = { Fade: 0, Zoom: 1, Slide: 2, None: 3, Gnome: 4, Cosmic: 5 };
const TransitionEasing = { OutCubic: 0, OutQuad: 1, InOutCubic: 2, OutBack: 3, Linear: 4 };
const WorkspaceSwitchTransition = { Slide: 0, Fade: 1, None: 2 };
const GridMode = { Scroll: 0, Pages: 1 };
const GridScaleBasis = { Physical: 0, Resolution: 1 };
const GridSearchAlign = { Center: 0, Start: 1 };
const GridAnimation = { FadeDown: 0, FadeUp: 1, Scale: 2, Fade: 3, FollowStyle: 4, SlideUp: 5, SlideDown: 6 };
const SearchPlacement = { Top: 0, Bottom: 1, Left: 2, Right: 3 };
const GridWorkspacesPlacement = { AboveDock: 0, AboveSearch: 1 };
const GridOrientation = { Auto: 0, Vertical: 1, Horizontal: 2 };
const SearchMode = { View: 0, Windows: 1 };
// Pixels cut off every edge of a panel whose background is dropped (the theme's edge line).
const PanelEdgeTrim = 2;
const PanelBackground = { Transparent: 0, Translucent: 1, Panel: 2 };
const PanelInOverview = { Hidden: 0, Overlay: 1, Panel: 2 };
const PanelEdge = { Auto: 0, Top: 1, Bottom: 2, Left: 3, Right: 4 };
const DockEdge = { Top: 0, Bottom: 1, Left: 2, Right: 3 };

// Workspace boxes (WorkspaceBoxes.qml): look of boxes next to the current one,
// and how far from the current one a box still gets its own window grid.
const WorkspaceBox = { NeighbourScale: 0.88, NeighbourOpacity: 0.55, LiveRange: 1.6 };

// Turn a WorkspaceWallpapers entry (absolute path or URL) into an Image source.
// Returns "" for an empty entry, which means "use the Plasma wallpaper".
function wallpaperUrl(entry) {
    const value = (entry === undefined || entry === null) ? "" : entry.toString().trim();
    if (value === "") {
        return "";
    }
    return value.startsWith("/") ? "file://" + encodeURI(value) : value;
}

// Effective strip size in percent. -1 means automatic: 13 normally; with the workspace boxes
// the strip is hidden unless ShowStripWithBoxes asks for the small GNOME-style one (6).
function stripScale(configured, boxed, withBoxes) {
    return configured < 0 ? (boxed ? (withBoxes ? 6 : 0) : 13) : configured;
}

// Is this dock window on the given screen edge (0 Top, 1 Bottom, 2 Left, 3 Right)? Horizontal
// panels belong to the top or bottom half, vertical ones to the left or right half.
function onEdge(window, geometry, edge) {
    const x = window.x - geometry.x + window.width / 2;
    const y = window.y - geometry.y + window.height / 2;
    const horizontal = window.width >= window.height;
    switch (edge) {
    case 0: return horizontal && y < geometry.height / 2;
    case 1: return horizontal && y >= geometry.height / 2;
    case 2: return !horizontal && x < geometry.width / 2;
    default: return !horizontal && x >= geometry.width / 2;
    }
}


// Indexes of the panel windows hidden by another panel drawn over them. The overview mirrors
// every panel window, so two panels on the same spot were drawn twice (a doubled clock). A panel
// is skipped when a higher one covers at least half of its area; panels that merely sit side by side
// or one under the other are all kept. `windows` need x, y, width, height and stackingOrder.
function coveredPanels(windows) {
    const covered = [];
    for (let i = 0; i < windows.length; ++i) {
        const a = windows[i];
        for (let j = 0; j < windows.length; ++j) {
            const b = windows[j];
            if (i === j || b.stackingOrder < a.stackingOrder) {
                continue;
            }
            const w = Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x);
            const h = Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y);
            if (w > 0 && h > 0 && w * h * 2 >= a.width * a.height) {
                covered.push(i);
                break;
            }
        }
    }
    return covered;
}

// Does PanelInOverview Panel keep this panel window? `panelCount` is the number of panels on the
// output that no other panel covers. Auto follows a lone panel wherever it is; with several it
// falls back to the top edge, the one place a panel is normally found.
function keepPanel(window, geometry, edge, panelCount) {
    if (edge === PanelEdge.Auto && panelCount === 1) {
        return true;
    }
    return onEdge(window, geometry, edge === PanelEdge.Auto ? DockEdge.Top : edge - 1);
}
