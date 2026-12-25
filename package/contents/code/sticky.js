.pragma library
.import "constants.js" as C
.import "geometry.js" as G
// --------------------------------------------------------- sticky edges
// Windows that touch share an edge. While one of them is resized, the shared
// edges of the others follow, so nothing overlaps and no gap opens up.
// Idea taken from "Sticky Window Snapping" by Toni Dietze (GPL-2.0-or-later),
// rewritten: edges only count as shared when the windows really face each
// other, the gap between them is kept as it was, and size limits are respected.

var rect = G.rect, right = G.right, bottom = G.bottom, area = G.area;
var overlapArea = G.overlapArea, edgeOf = G.edgeOf;

// Links of `b` to the edges of the resized window `a`.
// o: { tol: how far apart two edges may be and still count as shared,
//      aligned: also keep edges of stacked windows in line,
//      area: free screen area (edges lying on its border are not shared) }
// returns null or { l, r, t, b } with { e: edge of b, off: edge(a) - edge(b) }
function stickyLink(a, b, o) {
    const tol = Math.max(0, o.tol);
    const minShared = 8;                        // a few pixels of common border
    const vOver = Math.min(bottom(a), bottom(b)) - Math.max(a.y, b.y) >= minShared;
    const hOver = Math.min(right(a), right(b)) - Math.max(a.x, b.x) >= minShared;
    const ar = o.area;
    const onBorder = {
        l: ar ? Math.abs(a.x - ar.x) <= C.STICKY_LINE_PX : false,
        r: ar ? Math.abs(right(a) - right(ar)) <= C.STICKY_LINE_PX : false,
        t: ar ? Math.abs(a.y - ar.y) <= C.STICKY_LINE_PX : false,
        b: ar ? Math.abs(bottom(a) - bottom(ar)) <= C.STICKY_LINE_PX : false
    };
    const link = { l: null, r: null, t: null, b: null };
    const near = function (x, y, t) { return Math.abs(x - y) <= t; };
    const mk = function (ea, eb) { return { e: eb, off: edgeOf(a, ea) - edgeOf(b, eb) }; };

    // facing edges: b left of / right of / above / below a
    if (vOver && !onBorder.l && near(a.x, right(b), tol)) link.l = mk("l", "r");
    if (vOver && !onBorder.r && near(right(a), b.x, tol)) link.r = mk("r", "l");
    if (hOver && !onBorder.t && near(a.y, bottom(b), tol)) link.t = mk("t", "b");
    if (hOver && !onBorder.b && near(bottom(a), b.y, tol)) link.b = mk("b", "t");

    if (o.aligned) {
        // windows in one column (stacked) keep their left/right edges in line,
        // windows in one row keep their top/bottom edges in line
        const stacked = hOver && (near(bottom(a), b.y, tol) || near(a.y, bottom(b), tol));
        const inRow = vOver && (near(right(a), b.x, tol) || near(a.x, right(b), tol));
        if (stacked && !link.l && !onBorder.l && near(a.x, b.x, 2)) link.l = mk("l", "l");
        if (stacked && !link.r && !onBorder.r && near(right(a), right(b), 2)) link.r = mk("r", "r");
        if (inRow && !link.t && !onBorder.t && near(a.y, b.y, 2)) link.t = mk("t", "t");
        if (inRow && !link.b && !onBorder.b && near(bottom(a), bottom(b), 2)) link.b = mk("b", "b");
    }
    return (link.l || link.r || link.t || link.b) ? link : null;
}

// New rect of a linked window `orig` after the resized window became `a`.
// moved: which edges of `a` the user has moved so far
// limits: { minW, minH, maxW, maxH, area }
function stickyRect(orig, link, a, moved, limits) {
    let x1 = orig.x, x2 = right(orig), y1 = orig.y, y2 = bottom(orig);
    const set = function (e, v) {
        if (e === "l") x1 = v; else if (e === "r") x2 = v; else if (e === "t") y1 = v; else y2 = v;
    };
    const keys = ["l", "r", "t", "b"];
    for (let i = 0; i < keys.length; i++) {
        const k = keys[i], ln = link[k];
        if (ln && moved[k]) set(ln.e, edgeOf(a, k) - ln.off);
    }
    // keep inside the free area, unless the window was already outside
    const ar = limits.area;
    if (ar) {
        x1 = Math.max(x1, Math.min(ar.x, orig.x));
        y1 = Math.max(y1, Math.min(ar.y, orig.y));
        x2 = Math.min(x2, Math.max(right(ar), right(orig)));
        y2 = Math.min(y2, Math.max(bottom(ar), bottom(orig)));
    }
    // size limits: the edge that was not pushed stays where it is
    const pinRight = x2 === right(orig) && x1 !== orig.x;
    const pinBottom = y2 === bottom(orig) && y1 !== orig.y;
    const w = Math.min(limits.maxW, Math.max(limits.minW, x2 - x1));
    const h = Math.min(limits.maxH, Math.max(limits.minH, y2 - y1));
    if (pinRight) x1 = x2 - w; else x2 = x1 + w;
    if (pinBottom) y1 = y2 - h; else y2 = y1 + h;
    return rect(Math.round(x1), Math.round(y1), Math.round(x2 - x1), Math.round(y2 - y1));
}

// Every window that shares an edge line with the resized window `a`, also
// through other windows: two small windows stacked next to a big one move
// together, a 2x2 grid moves along its middle lines, and so on.
// others: [{ id, r }], o: { tol, aligned, area }
// returns { id: { l, r, t, b } } with the same link format as stickyLink
function stickyGroup(a, others, o) {
    const out = {};
    const lines = [["l", true], ["r", true], ["t", false], ["b", false]];
    for (let n = 0; n < lines.length; n++) {
        const k = lines[n][0], vertical = lines[n][1];
        const pos = edgeOf(a, k);
        if (o.area) {
            const ar = o.area;
            const border = k === "l" ? ar.x : k === "r" ? right(ar) : k === "t" ? ar.y : bottom(ar);
            // the screen edge is no shared line
            if (Math.abs(pos - border) <= C.STICKY_LINE_PX) continue;
        }
        const found = groupOnLine(a, others, o, k, vertical, pos);
        for (let i = 0; i < found.length; i++) {
            const f = found[i];
            if (!out[f.id]) out[f.id] = { l: null, r: null, t: null, b: null };
            if (!out[f.id][k]) out[f.id][k] = { e: f.e, off: f.off };
        }
    }
    return out;
}

// span of a rect along a vertical or horizontal line
function spanOf(r, vertical) { return vertical ? [r.y, bottom(r)] : [r.x, right(r)]; }

// Which edge of b lies on the line at `pos` (k = the edge of a on it), and is
// it facing a or in line with it? null: not on the line (or not wanted).
function edgeOnLine(b, k, vertical, pos, o) {
    const tol = Math.max(0, o.tol);
    const lo = vertical ? b.x : b.y, hi = vertical ? right(b) : bottom(b);
    const before = Math.abs(hi - pos) <= tol && hi <= pos + 2;   // b ends at the line
    const after = Math.abs(lo - pos) <= tol && lo >= pos - 2;    // b starts at the line
    if (before === after) return null;
    const eb = before ? (vertical ? "r" : "b") : (vertical ? "l" : "t");
    const facing = before === (k === "l" || k === "t");
    if (!facing && (!o.aligned || Math.abs((before ? hi : lo) - pos) > 2)) return null;
    return { e: eb, facing: facing };
}

// the windows connected to a along one line, growing the group step by step
function groupOnLine(a, others, o, k, vertical, pos) {
    const tol = Math.max(0, o.tol);
    const members = [spanOf(a, vertical)], done = {}, found = [];
    let added = true;
    while (added) {
        added = false;
        for (let i = 0; i < others.length; i++) {
            const ob = others[i];
            if (done[ob.id]) continue;
            const on = edgeOnLine(ob.r, k, vertical, pos, o);
            if (!on) continue;
            const sb = spanOf(ob.r, vertical);
            const joined = members.some(function (sm) {
                const overlap = Math.min(sm[1], sb[1]) - Math.max(sm[0], sb[0]);
                return on.facing ? overlap >= 8 : overlap >= -tol;
            });
            if (!joined) continue;
            done[ob.id] = true;
            members.push(sb);
            added = true;
            found.push({ id: ob.id, e: on.e, off: pos - edgeOf(ob.r, on.e) });
        }
    }
    return found;
}
