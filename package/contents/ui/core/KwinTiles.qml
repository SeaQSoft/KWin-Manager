import QtQuick
import ".."
import "../../code/tiletree.js" as TT
import "../../code/tiling.js" as T
import "../../code/debug.js" as D
import "../../code/constants.js" as C

// Automatic tiling through KWin's own tiles (the ones of Meta+T): KWin then
// moves the neighbours itself, in sync, when an edge is dragged. This part
// builds the tile tree of a screen from the layout's rects, puts the windows
// in and gives the user's own tile layout back when it stops.
// If KWin does not do what is expected, it switches itself off for this
// session (journal: "kwin tiles") and the tiler places windows itself again.
// `tiler` is Tiler.qml.
Item {
    id: kt
    visible: false
    required property Tiler tiler

    property var saved: ({})        // screen name -> the user's own tree (given back)
    property var built: ({})        // screen name -> signature of the tree we made
    property var leavesOf: ({})     // screen name -> [tile] in layout order
    property var owned: ({})        // window id -> window we put into a tile
    property bool failed: false

    function available() { return !failed && tiler.adapter.tilingAvailable(); }
    function screenKey(out) { try { return String(out.name); } catch (e) { return ""; } }
    function rootOf(out) {
        try {
            return tiler.adapter.rootTileFor(out);
        } catch (e) { return null; }
    }
    function kids(t) { try { return t.tiles ? Array.from(t.tiles) : []; } catch (e) { return []; } }
    function geo(t) { const g = t.absoluteGeometry;
            return { x: g.x, y: g.y, width: g.width, height: g.height }; }

    // the tree of a tile as plain data, in the same form as tiletree.js
    function snapshot(t) {
        const ks = kids(t);
        if (!ks.length) return { leaf: 0, box: geo(t) };
        const dir = t.layoutDirection === 2 ? "v" : "h";
        const cuts = [];
        for (let i = 0; i + 1 < ks.length; i++) {
            const g = geo(ks[i]);
            cuts.push(dir === "h" ? g.x + g.width : g.y + g.height);
        }
        return { dir: dir, cuts: cuts, kids: ks.map(snapshot), box: geo(t), pad: t.padding };
    }

    function clear(root) {
        for (let guard = 0; kids(root).length && guard < 64; guard++) {
            const ks = kids(root);
            ks[ks.length - 1].remove();
        }
        return kids(root).length === 0;
    }

    function setPadding(t, pad) {
        try {
            t.padding = pad;
        } catch (e) { D.quiet("KwinTiles", "older KWin: no tile padding", e); }
        const ks = kids(t);
        for (let i = 0; i < ks.length; i++) setPadding(ks[i], pad);
    }

    // split `tile` like `node`; leaves[i] = the tile for rect i
    function buildInto(tile, node, leaves) {
        if (!node.kids) { leaves[node.leaf] = tile; return true; }
        const dir = node.dir === "h" ? 1 : 2;
        tile.split(dir);
        for (let guard = 0; kids(tile).length < node.kids.length && guard < 32; guard++) {
            const ks = kids(tile);
            ks[ks.length - 1].split(dir);
        }
        if (kids(tile).length !== node.kids.length) return false;
        for (let k = 0; k < node.cuts.length; k++) {
            const c = kids(tile)[k], g = geo(c);
            const d = Math.round(node.cuts[k] - (dir === 1 ? g.x + g.width : g.y + g.height));
            if (d !== 0) c.resizeByPixels(d, dir === 1 ? Qt.RightEdge : Qt.BottomEdge);
        }
        const ks = kids(tile);
        for (let k = 0; k < node.kids.length; k++)
            if (!buildInto(ks[k], node.kids[k], leaves)) return false;
        return true;
    }

    function assign(w, tile) {
        if (w.tile === tile) return;
        try { if (typeof tile.manage === "function") tile.manage(w); else w.tile = tile; }
        catch (e) { w.tile = tile; }
        owned[String(w.internalId)] = w;
    }

    // Puts `list` (windows in layout order) into tiles that match `rects`.
    // false: this layout can not be done with KWin's tiles - tile the old way.
    // the windows of one screen (w: one of them) into KWin's tiles in the
    // tiler's layout; false: KWin refused, the tiler places them itself
    function layOut(w, list) {
        const choice = tiler.choice, kind = choice.layoutFor(list.length);
        const o = choice.options(kind), area = tiler.areaFor(w);
        const pad = Math.round(o.gap / 2);
        o.margin = pad;
        const rects = T.arrange(kind, list.length, area, o);
        if (!apply(w.output, area, list, rects, pad)) { giveBack(w.output); return false; }
        for (let j = 0; j < list.length; j++) {
            tiler.animator.stopFor(list[j]);
            tiler.notePlaced(list[j], rects[j]);
        }
        return true;
    }
    // live: the tiles are there only while the user drags an edge (SnapTiles) -
    // apps follow a little behind then, so no "sits in its tile" check
    function apply(out, area, list, rects, pad, live) {
        if (!available()) return false;
        const root = rootOf(out);
        if (!root) return false;
        const tree = TT.build(rects, area);
        if (!tree || !TT.fits(tree, rects, pad, 3)) return false;
        const key = screenKey(out), sig = TT.signature(tree) + "/" + pad;
        if (!(key in saved)) {                      // the user's own layout, once
            const own = snapshot(root);
            // exactly our layout: left over from an earlier run (KWin was
            // stopped while it was there) - the user's own is "no tiles" then
            const leftOver = TT.sameShape(own, tree, C.KWIN_TILE_FIT_PX);
            saved[key] = leftOver ? { leaf: 0, box: own.box } : own;
            keep();
        }
        if (built[key] !== sig || !leavesOf[key]) {
            const leaves = [];
            if (!clear(root) || !buildInto(root, tree, leaves) || leaves.length !== rects.length)
                return giveUp("could not build the tiles");
            setPadding(root, pad);
            built[key] = sig;
            leavesOf[key] = leaves;
            if (!live) check.restart();
        }
        const leaves = leavesOf[key];
        for (let i = 0; i < list.length; i++) if (list[i]) assign(list[i], leaves[i]);
        if (live) delete lastRects[key];
        else lastRects[key] = { list: list, leaves: leaves, pad: pad };
        return true;
    }

    // a moment after building: does every window really sit in its tile?
    // (compared with the tile, so a size the user dragged is fine too)
    property var lastRects: ({})
    Timer {
        id: check
        interval: C.KWIN_TILE_CHECK_MS
        onTriggered: {
            for (const key in kt.lastRects) {
                const l = kt.lastRects[key], tol = C.KWIN_TILE_FIT_PX;
                for (let i = 0; i < l.list.length; i++) {
                    const w = l.list[i];                // (null: an empty tile)
                    if (!w || w.deleted || w.minimized) continue;
                    const g = w.frameGeometry, t = kt.geo(l.leaves[i]), p = l.pad;
                    if (Math.abs(g.x - (t.x + p)) > tol || Math.abs(g.y - (t.y + p)) > tol
                        || Math.abs(g.x + g.width - (t.x + t.width - p)) > tol
                        || Math.abs(g.y + g.height - (t.y + t.height - p)) > tol) {
                        kt.giveUp("window " + w.resourceClass + " is at " + Math.round(g.x) + "," +
                                Math.round(g.y) + " "
                                  + Math.round(g.width) + "x" + Math.round(g.height) +
                                          ", its tile at "
                                  + t.x + "," + t.y + " " + t.width + "x" + t.height +
                                          " (padding " + p + ")");
                        return;
                    }
                }
            }
            D.info("kwin tiles", "in place");
        }
    }

    function giveUp(why) {
        D.error("kwin tiles", "switched off for this session: " + why);
        failed = true;
        stop();
        tiler.schedule();
        return false;
    }

    // a window leaves the tiling (floating, minimized, closed)
    function release(w) {
        const id = String(w.internalId);
        if (!owned[id]) return;
        delete owned[id];
        if (!w.deleted) tiler.adapter.leaveTile(w);
    }

    // this screen is tiled the old way now (e.g. "one at a time"):
    // give the user's own layout back there
    function giveBack(out) {
        const key = screenKey(out);
        delete lastRects[key]; delete built[key]; delete leavesOf[key];
        if (!(key in saved)) return;
        if (restore(key)) delete saved[key];      // kept if it could not be given back
        keep();
    }

    // the user's own layout back on screen `key`; false if that did not work
    // (screen not there right now, KWin refused) - then it stays saved
    function restore(key) {
        const scr = tiler.adapter.screens()
                .filter(function (s) { return screenKey(s) === key; })[0];
        const root = scr ? rootOf(scr) : null;
        if (!root) { D.error("kwin tiles", "screen " + key + " not there: own layout kept", null);
            return false; }
        try {
            if (!clear(root)) return false;
            if (saved[key].kids && !buildInto(root, saved[key], [])) {
                D.error("kwin tiles", "own layout of " + key + " not rebuilt, kept", null);
                return false;
            }
            if (saved[key].pad !== undefined) setPadding(root, saved[key].pad);
            return true;
        } catch (e) {
            D.error("kwin tiles", "own layout not given back", e);
            return false;
        }
    }
    // a screen came back: give it its own layout if one is still waiting
    function retry() {
        let changed = false;
        for (const key in saved) {
            if (built[key]) continue;                 // our tree is in there on purpose
            if (restore(key)) { delete saved[key]; changed = true; }
        }
        if (changed) keep();
    }

    // tiling stops: windows out of the tiles, the user's own layout back
    function stop() {
        check.stop();
        for (const id in owned) {
            try {
                if (!owned[id].deleted) tiler.adapter.leaveTile(owned[id]);
            } catch (e) { D.quiet("KwinTiles", "window closing", e); }
        }
        const were = Object.keys(owned).map(function (id) { return owned[id]; });
        owned = ({});
        const left = {};
        for (const key in saved) if (!restore(key)) left[key] = saved[key];
        // KWin may move windows into the rebuilt tiles: ours stay out
        were.forEach(function (w) {
            try {
                if (!w.deleted && w.tile) tiler.adapter.leaveTile(w);
            } catch (e) { D.quiet("KwinTiles", "window closing", e); }
        });
        saved = left; built = ({}); leavesOf = ({}); lastRects = ({});
        keep();
    }

    // The user's own layout (Meta+T) is also kept in the settings: if KWin or
    // the script stops while our tree is in place, it comes back next start.
    function keep() {
        try {
            tiler.cfg.kwinTilesSaved = Object.keys(saved).length ? JSON.stringify(saved) : "";
        } catch (e) { D.error("KwinTiles", "own tiles not saved", e); }
    }
    Component.onCompleted: {
        let old = null;
        try {
            old = tiler.cfg.kwinTilesSaved ? JSON.parse(tiler.cfg.kwinTilesSaved) : null;
        } catch (e) { old = null; }
        if (!old) return;
        saved = old;
        // not tiling with KWin's tiles right now: give the layouts back at once
        if (!tiler.useKwinTiles) Qt.callLater(kt.stop);
    }
}
