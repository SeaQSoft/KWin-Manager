.pragma library
// Window Picker: where is room left after a snap, and how can it be split?
// No KWin here: tests/test_units.py checks it.
.import "geometry.js" as G

var MIN_W = 240, MIN_H = 180;          // smaller gaps are no room for a window

// area without the holes: the largest free rectangles (none smaller than
// MIN_W x MIN_H, none inside another one), biggest first
function freeRects(area, holes) {
    let free = [area];
    for (let i = 0; i < holes.length; i++) {
        const h = holes[i], next = [];
        for (let j = 0; j < free.length; j++) {
            const parts = cut(free[j], h);
            for (let k = 0; k < parts.length; k++) next.push(parts[k]);
        }
        free = next;
    }
    free = free.filter(function (r) { return r.width >= MIN_W && r.height >= MIN_H; });
    free = free.filter(function (r, i) {
        return !free.some(function (o, j) { return j !== i && G.contains(o, r) &&
                (G.area(o) > G.area(r) || j < i); });
    });
    return free.sort(function (a, b) { return G.area(b) - G.area(a); });
}
// r without h: up to four strips around h (left, right, above, below)
function cut(r, h) {
    if (G.overlapArea(r, h) <= 0) return [r];
    const out = [];
    if (h.x > r.x) out.push(G.rect(r.x, r.y, h.x - r.x, r.height));
    if (G.right(h) < G.right(r))
        out.push(G.rect(G.right(h), r.y, G.right(r) - G.right(h), r.height));
    if (h.y > r.y) out.push(G.rect(r.x, r.y, r.width, h.y - r.y));
    if (G.bottom(h) < G.bottom(r))
        out.push(G.rect(r.x, G.bottom(h), r.width, G.bottom(r) - G.bottom(h)));
    return out;
}

// Where a card dragged to p lands in the free rect f: one half (the one p
// is in, along the longer side) or all of f near the middle. A half that
// would be smaller than minArea (an eighth of the screen) is not offered.
function dropTarget(f, p, minArea) {
    const tall = f.height >= f.width;
    const half = tall ? G.rect(f.x, f.y, f.width, Math.round(f.height / 2))
                      : G.rect(f.x, f.y, Math.round(f.width / 2), f.height);
    if (G.area(half) < minArea) return { rect: f, part: "all" };
    const t = tall ? (p.y - f.y) / f.height : (p.x - f.x) / f.width;
    if (t < 0.35) return { rect: half, part: "first" };
    if (t > 0.65) return { rect: rest(f, half), part: "second" };
    return { rect: f, part: "all" };
}
// f without the part p took (p shares one side with f)
function rest(f, p) {
    if (p.width === f.width) {
        return p.y === f.y ? G.rect(f.x, G.bottom(p), f.width, G.bottom(f) - G.bottom(p))
                           : G.rect(f.x, f.y, f.width, p.y - f.y);
    }
    return p.x === f.x ? G.rect(G.right(p), f.y, G.right(f) - G.right(p), f.height)
                       : G.rect(f.x, f.y, p.x - f.x, f.height);
}

// the window still fits into r? (min: its smallest size, may be missing)
function fits(r, min) {
    return !min || ((min.width || 0) <= r.width && (min.height || 0) <= r.height);
}
