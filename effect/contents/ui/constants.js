/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Structure adapted from KWin's Cube effect constants.js (Vlad Zahorodnii).
*/

.pragma library

// Each object mirrors the enum of the same name in config/main.xml.
// Values are the zero-based index of the <choice>, in file order.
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
const GridAnimation = { FadeDown: 0, FadeUp: 1, Scale: 2, Fade: 3, FollowStyle: 4, SlideUp: 5, SlideDown: 6, None: 7 };
// The app grid's entrance at `phase` 0..1 under GridAnimation: opacity, scale and vertical shift as a
// share of its height. FollowStyle leaves all but a plain fade to the transition style.
function gridEntrance(anim, phase) {
    const slides = anim === GridAnimation.SlideUp || anim === GridAnimation.SlideDown;
    const travel = anim === GridAnimation.FadeDown ? -0.08 : anim === GridAnimation.FadeUp ? 0.08
        : anim === GridAnimation.SlideUp ? 1 : anim === GridAnimation.SlideDown ? -1 : 0;
    return {
        opacity: anim === GridAnimation.None ? (phase > 0 ? 1 : 0) : slides ? Math.min(1, phase * 4) : phase,
        scale: anim === GridAnimation.Scale ? 0.92 + 0.08 * phase : 1,
        shift: (1 - phase) * travel
    };
}
const GridOrientation = { Auto: 0, Vertical: 1, Horizontal: 2 };
const SearchMode = { View: 0, Windows: 1 };
// Icon sizes in Auto mode (GridIconSizeAuto, DockSizeAuto): a design size at 96 dpi, scaled by how
// big the display really is but only within 85-115 percent of it. Following the display fully made
// a 14" 1080p laptop panel (1.6x the density) draw 157 px grid icons: the screen then holds fewer
// apps than a monitor, the opposite of what a small screen needs.
const GridIconDesign = 96;
const DockIconDesign = 48;
function autoIconScale(displayScale) {
    return Math.max(0.85, Math.min(1.15, displayScale));
}
// Real-size scale of a display (1 = 96 dpi) from Qt's Screen.pixelDensity (px per mm) and the
// output scale; 1 when the display does not report its size.
function displayScale(pixelDensity, pixelRatio) {
    return pixelDensity > 0 ? pixelDensity / Math.max(1, pixelRatio) / (96 / 25.4) : 1;
}

// Pixels cut off every edge of a panel whose background is dropped (the theme's edge line).
const PanelEdgeTrim = 2;
const PanelBackground = { Transparent: 0, Translucent: 1, Panel: 2 };
const PanelInOverview = { Hidden: 0, Overlay: 1, Panel: 2 };
const PanelEdge = { Auto: 0, Top: 1, Bottom: 2, Left: 3, Right: 4 };
const DockEdge = { Top: 0, Bottom: 1, Left: 2, Right: 3 };

// Workspace boxes (WorkspaceBoxes.qml): look of boxes next to the current one,
// and how far from the current one a box still gets its own window grid.
const WorkspaceBox = { NeighbourScale: 0.88, NeighbourOpacity: 0.55, LiveRange: 1.6, Peek: 0.03 };

// Turn a WorkspaceWallpapers entry (absolute path or URL) into an Image source.
// Returns "" for an empty entry, which means "use the Plasma wallpaper".
function wallpaperUrl(entry) {
    const value = (entry === undefined || entry === null) ? "" : entry.toString().trim();
    if (value === "") {
        return "";
    }
    return value.startsWith("/") ? "file://" + encodeURI(value) : value;
}

// Effective strip size in percent. -1 means automatic: 13 normally, a small GNOME-style 6 next to
// the workspace boxes. Whether the strip shows at all is ShowWorkspaces' call alone.
function stripScale(configured, boxed) {
    return configured < 0 ? (boxed ? 6 : 13) : configured;
}

// Where the dots band of thickness `size` goes when it is next to the workspaces: right outside
// `content` (the workspace box or the window grid, {x, y, width, height}) on `edge`, `gap` further out.
function dotsBand(edge, content, size, gap) {
    if (edge === Placement.Left || edge === Placement.Right) {
        const x = edge === Placement.Left ? content.x - gap - size : content.x + content.width + gap;
        return { x: x, y: content.y, width: size, height: content.height };
    }
    const y = edge === Placement.Top ? content.y - gap - size : content.y + content.height + gap;
    return { x: content.x, y: y, width: content.width, height: size };
}

// The current workspace box: `scale` of `room`, the whole overview area, as if nothing else were on it,
// and centred there. `area`, what the other elements leave, only moves it aside, and shrinks it by what
// still does not fit.
function fitBox(room, area, aspect, scale) {
    const width = Math.max(1, Math.min(area.width, room.width * scale, Math.min(area.height, room.height * scale) * aspect));
    const height = width / aspect;
    const place = (start, length, from, space, size) => Math.max(from, Math.min(start + (length - size) / 2, from + space - size));
    return { x: place(room.x, room.width, area.x, area.width, width),
             y: place(room.y, room.height, area.y, area.height, height), width: width, height: height };
}

// The box under WorkspaceBoxScaleAuto: as large as fits in `area`, what the other elements leave, and
// centred there. Along the carousel it keeps `spacing` and a peek of each neighbour free, `margin` across.
function fillBox(area, aspect, vertical, spacing, margin) {
    const length = vertical ? area.height : area.width;
    // A neighbour is drawn NeighbourScale small about its own centre, so it starts that much further out.
    const inset = (1 - WorkspaceBox.NeighbourScale) / 2;
    const along = Math.max(1, (length - 2 * (spacing + WorkspaceBox.Peek * length)) / (1 + 2 * inset));
    const maxWidth = vertical ? area.width - 2 * margin : along;
    const maxHeight = vertical ? along : area.height - 2 * margin;
    const width = Math.max(1, Math.min(maxWidth, maxHeight * aspect));
    const height = width / aspect;
    return { x: area.x + (area.width - width) / 2, y: area.y + (area.height - height) / 2, width: width, height: height };
}

// Layout settings: the overview docks its elements on edges (border), the application grid stacks
// its own in a column (stack).
const WorkspaceOrientation = { Horizontal: 0, Vertical: 1 };
// ThumbnailsPosition and DotsPosition; SearchPosition has no Auto and matches Placement.
const ElementPosition = { Auto: 0, Top: 1, Bottom: 2, Left: 3, Right: 4 };
const SearchPosition = { Top: 0, Bottom: 1, Left: 2, Right: 3 };
const OverviewElement = { Thumbnails: 0, Search: 1, Dots: 2 };
const GridElement = { Search: 0, Apps: 1, Thumbnails: 2 };

// "Name:before:after,..." (margins in pixels along the axis) -> { order: [id], margins: [{before,
// after}] by id }. Ids index `elements`. Any text is a usable layout: unknown names and repeats are
// dropped, missing elements follow in default order and a bad or negative margin is 0.
function parseStack(text, elements) {
    const names = Object.keys(elements);
    const pixels = value => Math.max(0, parseInt(value, 10) || 0);
    const order = [], margins = names.map(() => ({ before: 0, after: 0 }));
    for (const entry of String(text).split(",")) {
        const parts = entry.split(":");
        const id = names.indexOf(parts[0].trim());
        if (id < 0 || order.includes(id)) {
            continue;
        }
        order.push(id);
        margins[id] = { before: pixels(parts[1]), after: pixels(parts[2]) };
    }
    // A missing element goes where it stands by default, so that a stack saved before it existed keeps
    // it on its side of the others.
    names.forEach((unused, id) => {
        if (!order.includes(id)) {
            const next = order.findIndex(other => other > id);
            order.splice(next < 0 ? order.length : next, 0, id);
        }
    });
    return { order: order, margins: margins };
}

function overviewStack(c) {
    return parseStack(c.OverviewStack, OverviewElement);
}

function gridStack(c) {
    return parseStack(c.GridStack, GridElement);
}

// The edge (a Placement value) an ElementPosition stands for: Auto is where COSMIC puts its
// workspace list, on the left of vertical workspaces and on top of horizontal ones.
function resolveEdge(position, vertical) {
    if (position === ElementPosition.Auto) {
        return vertical ? Placement.Left : Placement.Top;
    }
    return position - 1;
}

// The edge of each overview element, by OverviewElement id.
function overviewEdges(c) {
    const vertical = c.WorkspaceOrientation === WorkspaceOrientation.Vertical;
    return [resolveEdge(c.ThumbnailsPosition, vertical), c.SearchPosition, resolveEdge(c.DotsPosition, vertical)];
}

function stripEdge(c) {
    return overviewEdges(c)[OverviewElement.Thumbnails];
}

function isSide(edge) {
    return edge === Placement.Left || edge === Placement.Right;
}

// `rect` without the `size` it gives up on `edge`.
function inset(rect, edge, size) {
    const taken = Math.min(size, isSide(edge) ? rect.width : rect.height);
    return { x: rect.x + (edge === Placement.Left ? taken : 0), y: rect.y + (edge === Placement.Top ? taken : 0),
             width: rect.width - (isSide(edge) ? taken : 0), height: rect.height - (isSide(edge) ? 0 : taken) };
}

// The one placement rule of the overview: in `order`, each element takes a band off its edge of what
// is left, so an earlier one is further out on a shared edge and owns the corner with another.
// sizes[id] is the band's thickness (0 = hidden); margins[id].before / .after keep that much free
// towards the screen edge and towards the centre. Returns { rects: by id, rest: for the workspaces }.
function border(order, edges, sizes, width, height, margins) {
    const rects = [];
    let rest = { x: 0, y: 0, width: width, height: height };
    for (const id of order) {
        const edge = edges[id], shown = sizes[id] > 0;
        const m = margins && shown ? margins[id] : { before: 0, after: 0 };
        const from = inset(rest, edge, m.before);
        const left = inset(from, edge, sizes[id]);
        rects[id] = { x: edge === Placement.Right ? from.x + left.width : from.x,
                      y: edge === Placement.Bottom ? from.y + left.height : from.y,
                      width: isSide(edge) ? from.width - left.width : from.width,
                      height: isSide(edge) ? from.height : from.height - left.height };
        rest = inset(left, edge, m.after);
    }
    return { rects: rects, rest: rest };
}

// The next shown element further in than `id` on the same edge, or -1.
function nextOnEdge(order, edges, shown, id) {
    const next = order.slice(order.indexOf(id) + 1).find(other => shown[other] > 0 && edges[other] === edges[id]);
    return next === undefined ? -1 : next;
}

// `band` narrowed, along its edge, to the part that is symmetric about the screen's middle, so that
// what is centred in it stays centred on the screen beside an element on a neighbouring edge.
function centred(band, edge, width, height) {
    const centre = (from, length, screen) => {
        const half = Math.min(screen / 2 - from, from + length - screen / 2);
        return half > 0 ? [screen / 2 - half, 2 * half] : [from, length];
    };
    if (isSide(edge)) {
        const [y, h] = centre(band.y, band.height, height);
        return { x: band.x, y: y, width: band.width, height: h };
    }
    const [x, w] = centre(band.x, band.width, width);
    return { x: x, y: band.y, width: w, height: band.height };
}

// The screen edge (a Placement value) on the side of `main` where `element` comes in `order`.
function sideOf(vertical, order, element, main) {
    if (order.indexOf(element) < order.indexOf(main)) {
        return vertical ? Placement.Top : Placement.Left;
    }
    return vertical ? Placement.Bottom : Placement.Right;
}

// Rects of the elements stacked along one axis, indexed by element id. Those ordered before `main`
// pile up from the start, those after it from the end, and `main` takes what is left. sizes[id] is
// the thickness along the axis (0 = hidden, margins included; the entry for `main` is ignored).
// margins[id].before / .after keep that much free on either side of the element.
function stack(vertical, order, sizes, main, width, height, margins) {
    const length = vertical ? height : width;
    const rects = [];
    const rect = (from, size) => vertical ? { x: 0, y: from, width: width, height: size }
                                          : { x: from, y: 0, width: size, height: height };
    const margin = id => margins ? margins[id] : { before: 0, after: 0 };
    const at = order.indexOf(main);
    let start = 0, end = length;
    for (const id of order.slice(0, at)) {
        const m = margin(id), shown = sizes[id] > 0;
        rects[id] = rect(start + (shown ? m.before : 0), sizes[id]);
        start += shown ? m.before + sizes[id] + m.after : 0;
    }
    for (const id of order.slice(at + 1).reverse()) {
        const m = margin(id), shown = sizes[id] > 0;
        end -= shown ? m.after + sizes[id] : 0;
        rects[id] = rect(end, sizes[id]);
        end -= shown ? m.before : 0;
    }
    const m = margin(main);
    rects[main] = rect(start + m.before, Math.max(0, end - start - m.before - m.after));
    return rects;
}

// The room above and below a search bar on the top or bottom edge: 1.5 grid units (`unit`) and 0.5.
// Where visible dots are the neighbour they bring their own gap, and the bar's transparent `padding`
// reaches into it, so the space is not counted twice and the workspace box keeps its size.
function searchGaps(order, edges, shown, unit, padding) {
    const search = OverviewElement.Search, dots = OverviewElement.Dots, edge = edges[search];
    const inner = !isSide(edge) && nextOnEdge(order, edges, shown, search) === dots;
    const outer = !isSide(edge) && shown[dots] > 0 && nextOnEdge(order, edges, shown, dots) === search;
    const dotsBelow = edge === Placement.Top ? inner : outer;
    const dotsAbove = edge === Placement.Top ? outer : inner;
    return { above: dotsAbove ? -padding : 1.5 * unit, below: dotsBelow ? -padding : 0.5 * unit };
}

// The search bar's rect in its `band`, `above` down it on a vertical axis; filling the width on a
// horizontal one.
function searchRect(vertical, band, width, height, above) {
    if (vertical) {
        return { x: band.x + (band.width - width) / 2, y: band.y + above, width: width, height: height };
    }
    return { x: band.x, y: band.y + (band.height - height) / 2, width: width, height: height };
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
