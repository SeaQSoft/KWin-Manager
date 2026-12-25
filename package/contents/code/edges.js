.pragma library
.import "geometry.js" as G
// Screen edges: push a window against an edge or corner to tile it,
// hold it longer to grow up to the next window.

var rect = G.rect, right = G.right, bottom = G.bottom, area = G.area;
var overlapArea = G.overlapArea, edgeOf = G.edgeOf;

// Zone fractions of every edge target, same format as layouts.js zones.
const TARGETS = {
    max:    { x: 0,   y: 0,   w: 1,   h: 1 },
    top:    { x: 0,   y: 0,   w: 1,   h: 0.5 },
    bottom: { x: 0,   y: 0.5, w: 1,   h: 0.5 },
    left:   { x: 0,   y: 0,   w: 0.5, h: 1 },
    right:  { x: 0.5, y: 0,   w: 0.5, h: 1 },
    tl:     { x: 0,   y: 0,   w: 0.5, h: 0.5 },
    tr:     { x: 0.5, y: 0,   w: 0.5, h: 0.5 },
    bl:     { x: 0,   y: 0.5, w: 0.5, h: 0.5 },
    br:     { x: 0.5, y: 0.5, w: 0.5, h: 0.5 }
};

function zoneFor(name) { return TARGETS[name] || null; }

// Which edge or corner is the cursor pushing against?
//   p        cursor position
//   scr      geometry of the screen under the cursor
//   o        { distance, cornerPercent, top, sides, bottom, corners }
//   blocked  { left, right, top, bottom }: true where another screen continues,
//            the cursor just passes over to it there, so that edge never triggers
// Returns "top", "bottom", "left", "right", "tl", "tr", "bl", "br" or "".
function edgeAt(p, scr, o, blocked) {
    blocked = blocked || {};
    const d = Math.max(1, o.distance);
    const nearL = !blocked.left && p.x - scr.x < d;
    const nearR = !blocked.right && right(scr) - 1 - p.x < d;
    const nearT = !blocked.top && p.y - scr.y < d;
    const nearB = !blocked.bottom && bottom(scr) - 1 - p.y < d;
    if (!nearL && !nearR && !nearT && !nearB) return "";

    if (o.corners) {
        const cw = scr.width * o.cornerPercent / 100;
        const ch = scr.height * o.cornerPercent / 100;
        const inL = p.x - scr.x < cw, inR = right(scr) - p.x <= cw;
        const inT = p.y - scr.y < ch, inB = bottom(scr) - p.y <= ch;
        if ((nearT && inL) || (nearL && inT)) return "tl";
        if ((nearT && inR) || (nearR && inT)) return "tr";
        if ((nearB && inL) || (nearL && inB)) return "bl";
        if ((nearB && inR) || (nearR && inB)) return "br";
    }
    if (nearT && o.top) return "top";
    if (nearL && o.sides) return "left";
    if (nearR && o.sides) return "right";
    if (nearB && o.bottom) return "bottom";
    return "";
}

// Which area edges does a target have to keep touching?
function anchorsOf(edge) {
    switch (edge) {
    case "top":    return { t: true };
    case "bottom": return { b: true };
    case "left":   return { l: true };
    case "right":  return { r: true };
    case "tl":     return { t: true, l: true };
    case "tr":     return { t: true, r: true };
    case "bl":     return { b: true, l: true };
    case "br":     return { b: true, r: true };
    default:       return {};
    }
}

// "Smart fill": a target shrinks around windows that are already tiled, so a
// new window never covers them. Dragging to the top while a window sits at the
// bottom gives the top half instead of a maximized window; a left half with a
// window in the bottom-left corner becomes the top-left quarter, and so on.
//   target    rect the edge would normally give
//   edge      edge name (see edgeAt)
//   blockers  rects of tiled windows on this screen
//   bounds    free screen area
//   minFrac   smallest result allowed, as a fraction of the area size
function fitFree(target, edge, blockers, bounds, minFrac) {
    const a = anchorsOf(edge);
    const minW = bounds.width * (minFrac || 0.2), minH = bounds.height * (minFrac || 0.2);
    const tol = 2;
    const t0 = rect(target.x, target.y, target.width, target.height);
    const touches = function (c) {
        return (!a.t || c.y <= t0.y + tol) && (!a.b || bottom(c) >= bottom(t0) - tol)
            && (!a.l || c.x <= t0.x + tol) && (!a.r || right(c) >= right(t0) - tol);
    };
    // top/bottom targets prefer to keep their full width, left/right their full height
    const horizontal = (a.t || a.b) && !(a.l || a.r);
    const vertical = (a.l || a.r) && !(a.t || a.b);
    const keepsSpan = function (c) {
        if (horizontal) return Math.abs(c.width - t0.width) <= tol;
        if (vertical) return Math.abs(c.height - t0.height) <= tol;
        return false;
    };
    let t = t0;
    for (let round = 0; round < blockers.length + 1; round++) {
        const hit = mostOverlap(t, blockers);
        if (!hit) return t;
        const cands = sidesOf(t, hit).filter(function (c) {
            return c.width >= minW && c.height >= minH && touches(c);
        });
        if (cands.length === 0) return target;          // no room: behave as if alone
        cands.sort(function (p, q) {
            const ks = (keepsSpan(q) ? 1 : 0) - (keepsSpan(p) ? 1 : 0);
            return ks !== 0 ? ks : area(q) - area(p);
        });
        t = cands[0];
    }
    return t;
}

// the blocker that covers most of t (a few pixels - shadows, gaps - do not count)
function mostOverlap(t, blockers) {
    let hit = null, best = 0;
    for (let i = 0; i < blockers.length; i++) {
        const ov = overlapArea(t, blockers[i]);
        if (ov > best && ov > 0.02 * area(t)) { best = ov; hit = blockers[i]; }
    }
    return hit;
}

// the parts of t above, below, left and right of hit
function sidesOf(t, hit) {
    return [
        rect(t.x, t.y, t.width, hit.y - t.y),
        rect(t.x, bottom(hit), t.width, bottom(t) - bottom(hit)),
        rect(t.x, t.y, hit.x - t.x, t.height),
        rect(right(hit), t.y, right(t) - right(hit), t.height)
    ];
}


// ---------------------------------------------------- hold to fill
// Held a little longer at an edge, a half or a quarter grows towards the
// middle of the screen until it meets the next window (or the screen edge).
// Only windows completely outside the first target count: one that the
// target already covers is left to smart fill.
// edge: left/right/top/bottom/tl/tr/bl/br, r: the first target,
// others: rects of the other windows, bounds: free area (minus margins)
function fillFree(edge, r, others, bounds, gap) {
    const g = Math.max(0, gap || 0);
    const box = { x1: r.x, x2: right(r), y1: r.y, y2: bottom(r) };
    const vOver = function (o) { return Math.min(box.y2, bottom(o)) - Math.max(box.y1, o.y) > 0; };
    const hOver = function (o) { return Math.min(box.x2, right(o)) - Math.max(box.x1, o.x) > 0; };
    // the nearest edge of another window in one direction (or the screen's)
    const limit = function (start, edgeOfOther, pick) {
        let lim = start;
        for (let i = 0; i < others.length; i++) {
            const v = edgeOfOther(others[i]);
            if (v !== null) lim = pick(lim, v);
        }
        return lim;
    };
    if (["left", "tl", "bl"].indexOf(edge) >= 0)            // grows to the right
        box.x2 = Math.max(box.x2, limit(right(bounds), function (o) {
            return vOver(o) && o.x >= box.x2 - 1 ? o.x - g : null; }, Math.min));
    if (["right", "tr", "br"].indexOf(edge) >= 0)           // grows to the left
        box.x1 = Math.min(box.x1, limit(bounds.x, function (o) {
            return vOver(o) && right(o) <= box.x1 + 1 ? right(o) + g : null; }, Math.max));
    if (["top", "tl", "tr"].indexOf(edge) >= 0)             // grows down
        box.y2 = Math.max(box.y2, limit(bottom(bounds), function (o) {
            return hOver(o) && o.y >= box.y2 - 1 ? o.y - g : null; }, Math.min));
    if (["bottom", "bl", "br"].indexOf(edge) >= 0)          // grows up
        box.y1 = Math.min(box.y1, limit(bounds.y, function (o) {
            return hOver(o) && bottom(o) <= box.y1 + 1 ? bottom(o) + g : null; }, Math.max));
    return rect(Math.round(box.x1), Math.round(box.y1), Math.round(box.x2 - box.x1),
            Math.round(box.y2 - box.y1));
}
