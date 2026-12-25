.pragma library
// Snapped windows into KWin's own tiles, so KWin resizes touching windows
// together itself - in the same frame, fully in sync.
// partition() cuts the screen area like KWin's tiles are cut (side by side or
// one above the other, again and again) so that every snapped window gets a
// tile of its own and the free room becomes empty tiles.
// A tile holds its window `pad` px inside (KWin's tile padding).

function rect(x, y, w, h) { return { x: x, y: y, width: w, height: h }; }
function right(r) { return r.x + r.width; }
function bottom(r) { return r.y + r.height; }
function inner(b, pad) { return rect(b.x + pad, b.y + pad, b.width - 2 * pad, b.height - 2 * pad); }
function near(a, b, tol) {
    return Math.abs(a.x - b.x) <= tol && Math.abs(a.y - b.y) <= tol &&
        Math.abs(right(a) - right(b)) <= tol && Math.abs(bottom(a) - bottom(b)) <= tol;
}
function overlaps(a, b) {
    return a.x < right(b) && b.x < right(a) && a.y < bottom(b) && b.y < bottom(a);
}

// a cut across box at c (axis "x": a vertical line) that no window crosses;
// moved to where the tile edge belongs (pad px beyond the window edge)
function cutAt(box, ids, rects, axis, c, pad, tol) {
    const lo = axis === "x" ? "x" : "y", hi = axis === "x" ? right : bottom;
    const from = box[lo], to = hi(box);
    if (c <= from + tol || c >= to - tol) return null;
    let before = null, after = null;
    for (let k = 0; k < ids.length; k++) {
        const r = rects[ids[k]];
        if (hi(r) <= c + tol) before = before === null ? hi(r) : Math.max(before, hi(r));
        else if (r[lo] >= c - tol) after = after === null ? r[lo] : Math.min(after, r[lo]);
        else return null;                                   // runs across the cut
    }
    if (before === null || after === null) return before === null && after === null ? null :
            (before !== null ? before + pad : after - pad);
    return Math.abs(after - before - 2 * pad) <= tol ? Math.round((before + after) / 2) :
            before + pad;
}

function part(box, ids, rects, pad, tol, out, depth) {
    if (depth > 24) return false;
    if (!ids.length) { out.push({ box: box, index: -1 }); return true; }
    if (ids.length === 1 && near(rects[ids[0]], inner(box, pad), tol)) {
        out.push({ box: box, index: ids[0] });
        return true;
    }
    const axes = ["x", "y"];
    for (let a = 0; a < 2; a++) {
        const axis = axes[a], cands = [];
        for (let k = 0; k < ids.length; k++) {
            const r = rects[ids[k]];
            if (axis === "x") cands.push(r.x - pad, right(r) + pad);
            else cands.push(r.y - pad, bottom(r) + pad);
        }
        cands.sort(function (p, q) { return p - q; });
        for (let k = 0; k < cands.length; k++) {
            const c = cutAt(box, ids, rects, axis, cands[k], pad, tol);
            if (c === null) continue;
            const one = axis === "x" ? rect(box.x, box.y, c - box.x, box.height) :
                    rect(box.x, box.y, box.width, c - box.y);
            const two = axis === "x" ? rect(c, box.y, right(box) - c, box.height) :
                    rect(box.x, c, box.width, bottom(box) - c);
            const a1 = ids.filter(function (i) { return overlaps(rects[i], one); });
            const a2 = ids.filter(function (i) { return overlaps(rects[i], two); });
            if (a1.length + a2.length !== ids.length) continue;
            const mark = out.length;
            if (part(one, a1, rects, pad, tol, out, depth + 1) &&
                    part(two, a2, rects, pad, tol, out, depth + 1)) return true;
            out.length = mark;
        }
    }
    return false;
}

// [{ box, index }] covering `area`: index = the window's rect, -1 = empty.
// null when the windows overlap or can not be cut apart like KWin's tiles.
function partition(area, rects, pad, tol) {
    for (let i = 0; i < rects.length; i++)
        for (let j = i + 1; j < rects.length; j++)
            if (overlaps(inner(rects[i], 2), rects[j]))          // more than rounding
                return null;
    const out = [];
    const ids = rects.map(function (r, i) { return i; });
    return part(rect(area.x, area.y, area.width, area.height), ids, rects, pad || 0, tol || 4,
            out, 0) ? out : null;
}

// do any two windows share an edge (only then is it worth it)
function touching(rects, gap, tol) {
    const g = gap + tol;
    for (let i = 0; i < rects.length; i++)
        for (let j = 0; j < rects.length; j++) {
            if (i === j) continue;
            const a = rects[i], b = rects[j];
            const vert = Math.abs(right(a) - b.x) <= g && a.y < bottom(b) && b.y < bottom(a);
            const horz = Math.abs(bottom(a) - b.y) <= g && a.x < right(b) && b.x < right(a);
            if (vert || horz) return true;
        }
    return false;
}
