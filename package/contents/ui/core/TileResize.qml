import QtQuick
import ".."
import "../../code/debug.js" as D
import "../../code/tiling.js" as T
import "../../code/constants.js" as C

// Resizing a tiled window by hand: the others follow live, the new main size is kept.
// `tiler` is Tiler.qml.
Item {
    visible: false
    id: resizer
    required property Tiler tiler

    // the main size a hand resize asks for (ratio 0.15–0.85), or null
    function mainRatio(w, r, list) {
        const idx = tiler.indexIn(list, w);
        const kind = tiler.choice.layoutFor(list.length);
        const a = tiler.areaFor(w), o = tiler.choice.options(kind);
        let main = null;
        if (kind === "tile" || kind === "spiral" || kind === "dwindle") {
            const m = kind === "tile" ? Math.min(tiler.cfg.tileMasters, list.length) : 1;
            if (idx >= 0 && idx < m) main = r;
            else if (idx >= m) {
                // a stack window: its inner edge is the border of the main area
                main = tiler.cfg.tileFlip ?
                        { x: r.x + r.width + o.gap, y: r.y, width: a.x +
                        a.width - o.margin - (r.x + r.width + o.gap), height: r.height }
                                    : { x: a.x + o.margin, y: r.y,
                                            width: r.x - o.gap - (a.x + o.margin),
                                            height: r.height };
            }
        } else if (kind === "centered" && idx === 0) main = r;
        if (!main || list.length < 2) return null;
        return T.ratioFrom(kind, main, a, o);
    }
    // after a hand resize: keep the new main size, put the others back
    function resized(w, r) {
        liveTimer.stop(); livePending = null;
        if (!tiler.isTiled(w)) return;
        const ratio = mainRatio(w, r, tiler.windowsOn(tiler.outputKey(w)));
        if (ratio !== null) { tiler.cfg.tileRatio = Math.round(ratio * 100);
                tiler.save(); }
        tiler.schedule();
    }
    // while an edge is dragged the other windows follow right away,
    // at most once per frame and without the glide
    property var livePending: null
    function liveResize(w, r) {
        if (!tiler.isTiled(w)) return;
        livePending = { w: w, r: r };
        if (liveTimer.running) return;          // the newest one goes at the end of the frame
        liveApply();
        liveTimer.start();
    }
    Timer { id: liveTimer; interval: C.FRAME_MS;
            onTriggered: if (resizer.livePending) { resizer.liveApply(); restart(); } }
    function liveApply() {
        const p = livePending; livePending = null;
        if (!p || !tiler.isTiled(p.w)) return;
        const list = tiler.windowsOn(tiler.outputKey(p.w));
        const ratio = mainRatio(p.w, p.r, list);
        if (ratio === null) return;
        const kind = tiler.choice.layoutFor(list.length);
        const o = tiler.choice.options(kind); o.ratio = ratio;
        const rects = T.arrange(kind, list.length, tiler.areaFor(p.w), o);
        tiler.beginApply();
        for (let j = 0; j < list.length; j++) {
            const o2 = list[j], r = rects[j];
            if (tiler.adapter.sameWin(o2, p.w) || !r) continue;
            const rc = tiler.adapter.wholeRect(r);
            delete tiler.animator.anims[tiler.key(o2)];
            tiler.placed[tiler.key(o2)] = { x: rc.x, y: rc.y, width: rc.width, height: rc.height };
            try {
                if (!tiler.adapter.sameRect(o2.frameGeometry, rc)) o2.frameGeometry = rc;
            } catch (e) { D.quiet("TileResize", "window closing", e); }
        }
        tiler.endApply();
    }
}
