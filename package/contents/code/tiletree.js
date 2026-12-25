.pragma library
// Turns the rects of a tiling layout into a tree of splits, the way KWin's own
// tiles are built: a node splits its box side by side ("h") or one above the
// other ("v") into 2 or more parts; a leaf holds one window.
//   node: { dir: "h"|"v", cuts: [x or y between the parts], kids: [...], box }
//   leaf: { leaf: index of the rect, box }
// A layout whose rects overlap or can not be cut that way gives null.

function box(x, y, w, h) { return { x: x, y: y, width: w, height: h }; }

// split the rects `ids` along one axis; null if no cut runs between them
function groups(rects, ids, axis) {
    let lo = axis === "h" ? "x" : "y", size = axis === "h" ? "width" : "height";
    let s = ids.slice().sort(function (a, b) { return rects[a][lo] - rects[b][lo]; });
    let out = [[s[0]]], cuts = [];
    let end = rects[s[0]][lo] + rects[s[0]][size];
    for (let i = 1; i < s.length; i++) {
        let r = rects[s[i]];
        if (r[lo] >= end - 0.5) {
            cuts.push((end + r[lo]) / 2);           // the middle of the gap
            out.push([s[i]]);
        } else {
            out[out.length - 1].push(s[i]);
        }
        end = Math.max(end, r[lo] + r[size]);
    }
    return out.length > 1 ? { parts: out, cuts: cuts } : null;
}

function node(rects, ids, b) {
    if (ids.length === 1) return { leaf: ids[0], box: b };
    let axes = ["h", "v"];
    for (let a = 0; a < 2; a++) {
        let g = groups(rects, ids, axes[a]);
        if (!g) continue;
        let kids = [];
        for (let k = 0; k < g.parts.length; k++) {
            let from = k === 0 ? null : g.cuts[k - 1], to = k === g.cuts.length ? null : g.cuts[k];
            let kb = axes[a] === "h"
                ? box(from === null ? b.x : from, b.y,
                        (to === null ? b.x + b.width : to) - (from === null ? b.x : from), b.height)
                : box(b.x, from === null ? b.y : from, b.width,
                        (to === null ? b.y + b.height : to) - (from === null ? b.y : from));
            let kid = node(rects, g.parts[k], kb);
            if (!kid) return null;
            kids.push(kid);
        }
        return { dir: axes[a], cuts: g.cuts, kids: kids, box: b };
    }
    return null;
}

// tree for `rects` inside `area` (the usable screen area), or null
function build(rects, area) {
    if (!rects || !rects.length) return null;
    let ids = [];
    for (let i = 0; i < rects.length; i++) if (rects[i]) ids.push(i);
    if (ids.length !== rects.length) return null;
    return node(rects, ids, box(area.x, area.y, area.width, area.height));
}

// leaves in the order of the rects they hold: [{ leaf, box }]
function leaves(t) {
    let out = [];
    (function walk(n) {
        if (n.kids) for (let i = 0; i < n.kids.length; i++) walk(n.kids[i]);
        else out[n.leaf] = n;
    })(t);
    return out;
}

// Does every window land where the layout wants it, when KWin shrinks each
// tile by `pad`? (No for e.g. a centered single window or uneven gaps.)
function fits(t, rects, pad, tol) {
    let ls = leaves(t);
    for (let i = 0; i < rects.length; i++) {
        let b = ls[i].box, r = rects[i];
        if (Math.abs(b.x + pad - r.x) > tol || Math.abs(b.y + pad - r.y) > tol
            || Math.abs(b.x + b.width - pad - (r.x + r.width)) > tol
            || Math.abs(b.y + b.height - pad - (r.y + r.height)) > tol) return false;
    }
    return true;
}

// a short text for "is it still the same tree?" (positions rounded)
// Do two trees cut the screen the same way (cuts at most `tol` px apart)?
// Works on built trees and on snapshots of KWin's tiles alike.
function sameShape(a, b, tol) {
    if (!a || !b) return false;
    if (!a.kids || !b.kids) return !a.kids && !b.kids;
    if (a.dir !== b.dir || a.cuts.length !== b.cuts.length || a.kids.length !== b.kids.length)
        return false;
    for (let i = 0; i < a.cuts.length; i++) if (Math.abs(a.cuts[i] - b.cuts[i]) > tol) return false;
    for (let i = 0; i < a.kids.length; i++) if (!sameShape(a.kids[i], b.kids[i], tol)) return false;
    return true;
}

function signature(t) {
    if (!t) return "";
    if (!t.kids) return "#";
    let s = t.dir + "[" + t.cuts.map(Math.round).join(",") + "](";
    for (let i = 0; i < t.kids.length; i++) s += (i ? "," : "") + signature(t.kids[i]);
    return s + ")";
}
