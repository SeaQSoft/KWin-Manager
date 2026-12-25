.pragma library
// Plain rect helpers: {x, y, width, height} in screen coordinates.

function rect(x, y, w, h) { return { x: x, y: y, width: w, height: h }; }

// r seen from `origin` (e.g. a screen rect in the overlay window's own coordinates)
function relativeTo(r, origin) { return rect(r.x - origin.x, r.y - origin.y, r.width, r.height); }

function right(r) { return r.x + r.width; }

function bottom(r) { return r.y + r.height; }

function area(r) { return Math.max(0, r.width) * Math.max(0, r.height); }

function overlapArea(a, b) {
    const w = Math.min(right(a), right(b)) - Math.max(a.x, b.x);
    const h = Math.min(bottom(a), bottom(b)) - Math.max(a.y, b.y);
    return w > 0 && h > 0 ? w * h : 0;
}

function edgeOf(r, e) {
    return e === "l" ? r.x : e === "r" ? right(r) : e === "t" ? r.y : bottom(r);
}

// Which edges did a resize move, compared with the start rect?
function resizedEdges(start, now) {
    const e = 0.5;
    return {
        l: Math.abs(now.x - start.x) > e,
        r: Math.abs(right(now) - right(start)) > e,
        t: Math.abs(now.y - start.y) > e,
        b: Math.abs(bottom(now) - bottom(start)) > e
    };
}

// a covers b completely
function contains(a, b) {
    return a.x <= b.x && a.y <= b.y && right(a) >= right(b) && bottom(a) >= bottom(b);
}
// rects: bottom to top. Indices of those you cannot see at all because one
// window above covers them completely (a maximized window, for example).
function hiddenBelow(rects) {
    const hidden = {};
    for (let i = 0; i < rects.length; i++) {
        for (let j = i + 1; j < rects.length; j++) {
            if (contains(rects[j], rects[i])) { hidden[i] = true; break; }
        }
    }
    return hidden;
}

// r grown to the app's smallest size (min: { width, height }), still inside
// area: a window that cannot be that small moves in instead of sticking out
function fitMinSize(r, min, area) {
    if (!min) return r;
    const w = Math.max(r.width, Math.min(min.width || 0, area.width));
    const h = Math.max(r.height, Math.min(min.height || 0, area.height));
    const x = Math.max(area.x, Math.min(r.x, right(area) - w));
    const y = Math.max(area.y, Math.min(r.y, bottom(area) - h));
    return rect(x, y, w, h);
}
