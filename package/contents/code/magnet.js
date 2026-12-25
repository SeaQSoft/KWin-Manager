.pragma library
.import "geometry.js" as G
.import "shake.js" as Sh
// Window magnet: edges of a moved or resized window stick to nearby edges,
// held back for a moment at window and screen borders.

var rect = G.rect, right = G.right, bottom = G.bottom, area = G.area;
var overlapArea = G.overlapArea, edgeOf = G.edgeOf;
var shakeTimed = Sh.shakeTimed, newShake = Sh.newShake, resizedEdges = G.resizedEdges;

// Moves the dragged rect so its edges stick to nearby edges.
//   r        current window rect
//   others   rects of the other windows
//   bounds   free screen area (used when o.screen is on)
//   o        { distance, windows, screen, gap, corners,
//              distanceX, distanceY (optional: per axis, see holdStep) }
//   edges    which edges may move: { l, r, t, b }. A move passes all four,
//            a resize only the edges that are being dragged.
// Snaps to: the screen border, the facing edge of a window beside / above /
// below, and the same edge of a window it is stacked with (to line them up).
// A window only goes into a screen corner (both axes at the border) when
// o.corners is on. Returns the new rect (unchanged if nothing is close).
function magnet(r, others, bounds, o, edges) {
    const d = Math.max(0, o.distance);
    const dX = o.distanceX === undefined ? d : Math.max(0, o.distanceX);
    const dY = o.distanceY === undefined ? d : Math.max(0, o.distanceY);
    const resist = Math.max(0, o.resist || 0);
    if (dX <= 0 && dY <= 0 && resist <= 0) return r;
    const c = candidates(r, others, bounds, o, dX, dY);
    const near = function (value, list, dist) { return nearest(value, list, dist, resist); };
    let x1 = r.x, x2 = right(r), y1 = r.y, y2 = bottom(r);
    if (edges.l && edges.r && edges.t && edges.b) {            // a move: shift the whole rect
        let sx = pick(near(x1, c.xs.l, dX), near(x2, c.xs.r, dX));
        let sy = pick(near(y1, c.ys.t, dY), near(y2, c.ys.b, dY));
        // both at the screen border = a corner: only on request
        if (!o.corners && sx && sy && sx.scr && sy.scr) {
            if (Math.abs(sx.diff) <= Math.abs(sy.diff)) sy = null; else sx = null;
        }
        if (sx) { x1 += sx.diff; x2 += sx.diff; }
        if (sy) { y1 += sy.diff; y2 += sy.diff; }
    } else {                                                   // a resize: only the moved edges
        const minSize = 40;
        const v = function (val, list, dist) { const n = near(val, list, dist); return n ? n.diff :
                null; };
        let k;
        if (edges.l && (k = v(x1, c.xs.l, dX)) !== null && x2 - (x1 + k) >= minSize) x1 += k;
        if (edges.r && (k = v(x2, c.xs.r, dX)) !== null && (x2 + k) - x1 >= minSize) x2 += k;
        if (edges.t && (k = v(y1, c.ys.t, dY)) !== null && y2 - (y1 + k) >= minSize) y1 += k;
        if (edges.b && (k = v(y2, c.ys.b, dY)) !== null && (y2 + k) - y1 >= minSize) y2 += k;
    }
    return rect(Math.round(x1), Math.round(y1), Math.round(x2 - x1), Math.round(y2 - y1));
}

// Candidates per edge: { p: position, s: side, scr: screen border }.
// s = +1: the edge is held back while it tries to go below p (it would slide
// into a window or off the screen), -1 the same above p, 0 = only line up.
function candidates(r, others, bounds, o, dX, dY) {
    const gap = Math.max(0, o.gap || 0);
    const xs = { l: [], r: [] }, ys = { t: [], b: [] };
    if (o.screen && bounds) {
        xs.l.push({ p: bounds.x, s: 1, scr: true });
                xs.r.push({ p: right(bounds), s: -1, scr: true });
        ys.t.push({ p: bounds.y, s: 1, scr: true });
                ys.b.push({ p: bottom(bounds), s: -1, scr: true });
    }
    if (!o.windows) return { xs: xs, ys: ys };
    for (let i = 0; i < others.length; i++) {
        const w = others[i];
        const vOver = Math.min(bottom(r), bottom(w)) - Math.max(r.y, w.y);
        const hOver = Math.min(right(r), right(w)) - Math.max(r.x, w.x);
        // beside each other: the facing edges meet (blocking while they share
        // a stretch, just touching at a corner otherwise)
        if (vOver > -dY) {
            xs.l.push({ p: right(w) + gap, s: vOver > 0 ? 1 : 0 });
            xs.r.push({ p: w.x - gap, s: vOver > 0 ? -1 : 0 });
        }
        if (hOver > -dX) {
            ys.t.push({ p: bottom(w) + gap, s: hOver > 0 ? 1 : 0 });
            ys.b.push({ p: w.y - gap, s: hOver > 0 ? -1 : 0 });
        }
        // stacked (one right above the other): line up left/right edges
        if (hOver > -dX &&
                (Math.abs(r.y - bottom(w) - gap) <= dY || Math.abs(bottom(r) + gap - w.y) <= dY)) {
            xs.l.push({ p: w.x, s: 0 });
            xs.r.push({ p: right(w), s: 0 });
        }
        // in a row (side by side): line up top/bottom edges
        if (vOver > -dY &&
                (Math.abs(r.x - right(w) - gap) <= dX || Math.abs(right(r) + gap - w.x) <= dX)) {
            ys.t.push({ p: w.y, s: 0 });
            ys.b.push({ p: bottom(w), s: 0 });
        }
    }
    return { xs: xs, ys: ys };
}

// smallest correction for one edge: a snap within dist, or holding it back up
// to `resist` pixels past a blocking edge. null: nothing near.
function nearest(value, list, dist, resist) {
    let best = null;
    for (let i = 0; i < list.length; i++) {
        const c = list[i];
        const diff = c.p - value;
        const held = c.s !== 0 && diff * c.s > 0 && Math.abs(diff) <= resist;
        if ((Math.abs(diff) <= dist || held) &&
                (best === null || Math.abs(diff) < Math.abs(best.diff)))
            best = { diff: diff, scr: !!c.scr };
    }
    return best;
}

function pick(a, b) {
    if (a === null) return b;
    if (b === null) return a;
    return Math.abs(a.diff) <= Math.abs(b.diff) ? a : b;
}
