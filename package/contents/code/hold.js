.pragma library
.import "constants.js" as C
.import "geometry.js" as G
.import "shake.js" as Sh
.import "magnet.js" as M
// Holding edges: while a window is moved (or an edge resized), an edge that
// runs into another window or the screen border stops there for a moment.

var rect = G.rect, right = G.right, bottom = G.bottom, edgeOf = G.edgeOf;
var shakeTimed = Sh.shakeTimed, newShake = Sh.newShake;

// Moving faster than this (px per ms, about 1800 px/s) passes every edge.
var FAST_SPEED = 1.8;
// A snapped edge lets go this many px beyond the snap distance.
var RELEASE_EXTRA = 6;

// --------------------------------------------------- holding edges
// While a window is moved (or an edge resized), an edge that runs into another
// window stops there and stays there. It lets go when
//   * the window is pulled back,
//   * the mouse is shaken (quick back and forth),
//   * the window is moved fast (FAST_SPEED),
//   * or the edge is pushed further than `resist` px for `holdMs`.
// Blocking edges: the free screen border (o.screen) and the facing edges of
// windows that share a stretch with the moved window.

function newHold(r) {
    return { x: null, y: null, passed: {}, free: false,
             sx: newShake(r.x + r.width / 2), sy: newShake(r.y + r.height / 2) };
}

// blockers for one edge: [{ key, p, s }] (s=+1: edge must stay >= p, -1: <= p)
function blockersFor(edge, r, others, bounds, o) {
    const out = [];
    const gap = Math.max(0, o.gap || 0);
    if (o.screen && bounds) {
        if (edge === "l") out.push({ key: "sl", p: bounds.x, s: 1 });
        if (edge === "r") out.push({ key: "sr", p: right(bounds), s: -1 });
        if (edge === "t") out.push({ key: "st", p: bounds.y, s: 1 });
        if (edge === "b") out.push({ key: "sb", p: bottom(bounds), s: -1 });
    }
    if (o.windows) {
        for (let i = 0; i < others.length; i++) {
            const w = others[i];
            const vOver = Math.min(bottom(r), bottom(w)) - Math.max(r.y, w.y);
            const hOver = Math.min(right(r), right(w)) - Math.max(r.x, w.x);
            if ((edge === "l" || edge === "r") && vOver > 0) {
                if (edge === "l") out.push({ key: "w" + i + "l", p: right(w) + gap, s: 1 });
                else out.push({ key: "w" + i + "r", p: w.x - gap, s: -1 });
            }
            if ((edge === "t" || edge === "b") && hOver > 0) {
                if (edge === "t") out.push({ key: "w" + i + "t", p: bottom(w) + gap, s: 1 });
                else out.push({ key: "w" + i + "b", p: w.y - gap, s: -1 });
            }
        }
    }
    return out;
}

// raw: where KWin would put the window now, prev: what we showed last time,
// edges: which edges move ({l,r,t,b}, all four for a move), now: ms
// o: { distance, windows, screen, gap, resist, holdMs }

// a clear shake lets go of everything for the rest of this drag
function checkShake(raw, st, now, edges, moving) {
    const cx = raw.x + raw.width / 2, cy = raw.y + raw.height / 2;
    const sx = moving ? cx : (edges.l ? raw.x : right(raw));
    const sy = moving ? cy : (edges.t ? raw.y : bottom(raw));
    if (shakeTimed(st.sx, sx, C.SHAKE_PX, now, C.SHAKE_WINDOW_MS) >= 3 ||
            shakeTimed(st.sy, sy, C.SHAKE_PX, now, C.SHAKE_WINDOW_MS) >= 3) {
        st.free = true; st.x = null; st.y = null;
    }
}

// pointer speed in px per ms, smoothed
function trackSpeed(raw, st, now) {
    const cx = raw.x + raw.width / 2, cy = raw.y + raw.height / 2;
    if (st.t !== undefined && now > st.t) {
        const v = Math.hypot(cx - st.cx, cy - st.cy) / (now - st.t);
        st.speed = st.speed === undefined ? v : st.speed * 0.3 + v * 0.7;
    }
    st.t = now; st.cx = cx; st.cy = cy;
    return st.speed || 0;
}

// lining up within the snap distance; a snapped axis lets go only a few
// pixels further out (no flicker at the border)
function align(raw, others, bounds, o, st, edges) {
    const keep = Math.max(0, o.distance) + RELEASE_EXTRA;
    const opts = {
        distance: o.distance, windows: o.windows, screen: o.screen, gap: o.gap, resist: 0,
        corners: o.corners,
        distanceX: st.snapX ? keep : o.distance,
        distanceY: st.snapY ? keep : o.distance
    };
    const r = M.magnet(raw, others, bounds, opts, edges);
    st.snapX = Math.abs(r.x - raw.x) >= 1 || Math.abs(right(r) - right(raw)) >= 1;
    st.snapY = Math.abs(r.y - raw.y) >= 1 || Math.abs(bottom(r) - bottom(raw)) >= 1;
    return r;
}

// the held edge h of one axis: still held, pushed through or let go?
function keepHold(h, raw, others, bounds, o, st, now) {
    const depth = (h.p - edgeOf(raw, h.edge)) * h.s;           // > 0: pushing into it
    const still = blockersFor(h.edge, raw, others, bounds, o).some(function (b) {
        return b.key === h.key;
    });
    if (depth <= 0 || !still) return null;                     // pulled back or slid past
    if (depth < o.resist) { h.pushSince = null; return h; }
    if (h.pushSince === null) h.pushSince = now;
    if (now - h.pushSince >= o.holdMs) { st.passed[h.key] = true; return null; }
    return h;
}

// did an edge of this axis cross a blocker since the last step?
function newlyCrossed(axisEdges, raw, prev, others, bounds, o, st, now) {
    let best = null;
    for (let c = 0; c < axisEdges.length; c++) {
        const e = axisEdges[c];
        const list = blockersFor(e, raw, others, bounds, o);
        for (let i = 0; i < list.length; i++) {
            const b = list[i];
            const before = (edgeOf(prev, e) - b.p) * b.s;      // >= 0: was on the free side
            const nowD = (edgeOf(raw, e) - b.p) * b.s;         // < 0: went past
            if (before >= -1 && nowD < 0 && !st.passed[b.key]) {
                if (best === null || before < best.before)
                    best = { key: b.key, p: b.p, s: b.s, edge: e, before: before };
            } else if (nowD >= 0 && st.passed[b.key]) {
                delete st.passed[b.key];                       // back on the free side
            }
        }
    }
    if (!best) return null;
    const h = { key: best.key, p: best.p, s: best.s, edge: best.edge, pushSince: null };
    if ((h.p - edgeOf(raw, h.edge)) * h.s >= o.resist) h.pushSince = now;
    return h;
}

// put the held edge on the blocking line
function pin(r, raw, h, ax, moving) {
    if (moving) {
        const d = h.p - edgeOf(raw, h.edge);
        return ax === "x" ? rect(raw.x + d, r.y, raw.width, r.height)
                          : rect(r.x, raw.y + d, r.width, raw.height);
    }
    let x1 = r.x, x2 = right(r), y1 = r.y, y2 = bottom(r);
    if (h.edge === "l") x1 = h.p; else if (h.edge === "r") x2 = h.p;
    else if (h.edge === "t") y1 = h.p; else y2 = h.p;
    return rect(x1, y1, x2 - x1, y2 - y1);
}

// raw: where KWin would put the window now, prev: what we showed last time,
// edges: which edges move ({l,r,t,b}, all four for a move), now: ms
// o: { distance, windows, screen, gap, resist, holdMs, corners }
function holdStep(raw, prev, others, bounds, o, st, now, edges) {
    const oo = Object.assign({}, o, { resist: Math.max(0, o.resist || 0),
                                      holdMs: o.holdMs === undefined ? 600 : o.holdMs });
    const moving = edges.l && edges.r && edges.t && edges.b;
    if (!st.free && oo.resist > 0) checkShake(raw, st, now, edges, moving);
    // a fast move passes everything
    if (trackSpeed(raw, st, now) > FAST_SPEED && moving) {
        st.x = null; st.y = null; st.snapX = false; st.snapY = false;
        return rect(raw.x, raw.y, raw.width, raw.height);
    }
    let r = align(raw, others, bounds, oo, st, edges);
    if (oo.resist <= 0 || st.free) { st.x = null; st.y = null; return r; }
    const axes = [["x", "l", "r"], ["y", "t", "b"]];
    for (let n = 0; n < axes.length; n++) {
        const ax = axes[n][0];
        let h = st[ax] ? keepHold(st[ax], raw, others, bounds, oo, st, now) : null;
        if (!h) {
            const es = [axes[n][1], axes[n][2]].filter(function (e) { return edges[e]; });
            h = newlyCrossed(es, raw, prev, others, bounds, oo, st, now);
        }
        st[ax] = h;
        if (h) r = pin(r, raw, h, ax, moving);
    }
    return rect(Math.round(r.x), Math.round(r.y), Math.round(r.width), Math.round(r.height));
}
