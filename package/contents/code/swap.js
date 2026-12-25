.pragma library
// Rules for swapping windows by drag (pure functions, no KWin).

// The dragged window must have moved this far (px) before a swap can arm.
.import "constants.js" as C
var MIN_MOVE = C.SWAP_MIN_MOVE;

// moved far enough from where the drag began?
function movedEnough(p, start) {
    return !!start && Math.hypot(p.x - start.x, p.y - start.y) > MIN_MOVE;
}

// the same place (within 2 px) – a window never swaps onto its own start place
function samePlace(a, b) {
    const t = C.SAME_PLACE_PX;
    return !!a && !!b && Math.abs(a.x - b.x) < t && Math.abs(a.y - b.y) < t
        && Math.abs(a.width - b.width) < t && Math.abs(a.height - b.height) < t;
}

// is point p over the window rect g?
function isOver(p, g) {
    return p.x >= g.x && p.x < g.x + g.width && p.y >= g.y && p.y < g.y + g.height;
}

// How far window g lies from r in a direction (centre cx, cy of r), or -1 if
// it is not that way. Windows that share a stretch with r come first.
function distanceIn(dir, r, g, cx, cy) {
    const ox = g.x + g.width / 2, oy = g.y + g.height / 2;
    const vOver = Math.min(r.y + r.height, g.y + g.height) - Math.max(r.y, g.y);
    const hOver = Math.min(r.x + r.width, g.x + g.width) - Math.max(r.x, g.x);
    if (dir === "left" && ox < cx - 1) return (cx - ox) + (vOver > 0 ? 0 : 5000) +
            Math.abs(cy - oy) * 0.5;
    if (dir === "right" && ox > cx + 1) return (ox - cx) + (vOver > 0 ? 0 : 5000) +
            Math.abs(cy - oy) * 0.5;
    if (dir === "up" && oy < cy - 1) return (cy - oy) + (hOver > 0 ? 0 : 5000) +
            Math.abs(cx - ox) * 0.5;
    if (dir === "down" && oy > cy + 1) return (oy - cy) + (hOver > 0 ? 0 : 5000) +
            Math.abs(cx - ox) * 0.5;
    return -1;
}

// Was r lying on top of g (more than `share` of the smaller one covered)?
// Then the two were stacked, not side by side, and swapping makes no sense.
function stacked(r, g, share) {
    if (!r || !g) return false;
    const w = Math.min(r.x + r.width, g.x + g.width) - Math.max(r.x, g.x);
    const h = Math.min(r.y + r.height, g.y + g.height) - Math.max(r.y, g.y);
    if (w <= 0 || h <= 0) return false;
    const small = Math.min(r.width * r.height, g.width * g.height);
    return small > 0 && w * h > small * (share || 0.5);
}

// The zone r is closest to, if every edge is within tol pixels of it;
// otherwise r itself. Swapped windows land exactly on a half or quarter
// instead of a few pixels off.
function cleanPlace(r, zones, tol) {
    let best = null, bestD = tol + 1;
    for (let i = 0; i < zones.length; i++) {
        const z = zones[i];
        const d = Math.max(Math.abs(z.x - r.x), Math.abs(z.y - r.y),
                Math.abs(z.x + z.width - r.x - r.width), Math.abs(z.y + z.height - r.y - r.height));
        if (d < bestD) { bestD = d; best = z; }
    }
    return best ? { x: best.x, y: best.y, width: best.width, height: best.height } :
            { x: r.x, y: r.y, width: r.width, height: r.height };
}

// How much of the smaller of r and g the two have in common (0..1).
function coverage(r, g) {
    const w = Math.min(r.x + r.width, g.x + g.width) - Math.max(r.x, g.x);
    const h = Math.min(r.y + r.height, g.y + g.height) - Math.max(r.y, g.y);
    const small = Math.min(r.width * r.height, g.width * g.height);
    return w > 0 && h > 0 && small > 0 ? w * h / small : 0;
}

// Edges that end up close to the work area's edges go right onto them
// (no thin gap at the top or the side after a swap).
function toAreaEdges(r, a, margin, tol) {
    const m = margin || 0;
    let x1 = r.x, y1 = r.y, x2 = r.x + r.width, y2 = r.y + r.height;
    if (Math.abs(x1 - (a.x + m)) <= tol) x1 = a.x + m;
    if (Math.abs(y1 - (a.y + m)) <= tol) y1 = a.y + m;
    if (Math.abs(x2 - (a.x + a.width - m)) <= tol) x2 = a.x + a.width - m;
    if (Math.abs(y2 - (a.y + a.height - m)) <= tol) y2 = a.y + a.height - m;
    return { x: x1, y: y1, width: x2 - x1, height: y2 - y1 };
}
