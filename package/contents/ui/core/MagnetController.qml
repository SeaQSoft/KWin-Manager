import QtQuick
import "../../code/hold.js" as H
import "../../code/debug.js" as D
import "../../code/constants.js" as C
import "../../code/sticky.js" as St
import "../../code/magnet.js" as M

// Window magnet and sticky edges: windows snap to each other and to the screen,
// touching windows resize together.
Item {
    visible: false
    id: magnet
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property SnapMemory snaps
    required property DragContext dragInfo
    required property WindowHolder holder
    property var dragOthers: []              // rects of the other windows (magnet)
    property var lastMagnet: null            // last rect the magnet produced
    property var holdState: null             // magnet edges held at a window (see M.holdStep)
    property var holdPrev: null              // rect shown in the last step
    // sticky edges: windows that follow the one being resized
    property var stickyLinks: []             // [{ w, orig, req, link, opacity, id }]
    property var stickyFaded: []             // [{ w, opacity }]
    property var stickyMoved: ({ l: false, r: false, t: false, b: false })
    property var stickyShakeW: null
    property var stickyShakeH: null
    function magnetOptions() {
        return { distance: settings.magnetDistance, windows: settings.magnetWindows,
                screen: settings.magnetScreen,
                 gap: settings.magnetGap ? settings.windowGap : 0,
                         resist: settings.magnetResist, holdMs: C.MAGNET_HOLD_MS,
                 corners: settings.magnetCorners };
    }
    // The magnet keeps an edge at a window it ran into, also when the mouse
    // jumps far past it in a fast move. Pull back, shake or push long to let go.
    function applyMagnet(w, edges, cur) {
        const g = cur || adapter.rectOf(w.frameGeometry);
        if (!holdState) { holdState = H.newHold(g); holdPrev = g; }
        const r = H.holdStep(g, holdPrev, dragOthers, adapter.areaOf(w), magnetOptions(),
                holdState, Date.now(), edges);
        holdPrev = r;
        lastMagnet = r;
        if (Math.abs(r.x - g.x) >= 1 || Math.abs(r.y - g.y) >= 1 ||
                Math.abs(r.width - g.width) >= 1 || Math.abs(r.height - g.height) >= 1)
            w.frameGeometry = Qt.rect(r.x, r.y, r.width, r.height);
    }
    // ------------------------------------------------------------ sticky edges
    function stickyStart(w) {
        stickyLinks = []; stickyFaded = [];
        stickyMoved = { l: false, r: false, t: false, b: false };
        const a = adapter.rectOf(w.frameGeometry);
        stickyShakeW = M.newShake(a.width);
        stickyShakeH = M.newShake(a.height);
        const area = adapter.areaOf(w);
        const cands = [], faded = [];
        const list = adapter.stacking();
        for (let i = 0; i < list.length; i++) {
            const o = list[i];
            if (!o || adapter.sameWin(o, w) || !o.normalWindow || o.minimized ||
                    !adapter.onCurrentDesktop(o) || !adapter.onCurrentActivity(o)) continue;
            if (o.output && w.output && !adapter.sameOutput(o.output, w.output)) continue;
            const big = o.fullScreen || adapter.sameRect(o.frameGeometry, area);
            if (big || !o.resizeable ||
                    adapter.isExcluded(o)) { faded.push({ w: o, opacity: o.opacity,
                    done: false }); continue; }
            cands.push({ id: String(o.internalId), r: adapter.rectOf(o.frameGeometry), w: o });
        }
        // every window on a shared line follows, also through other windows
        const group = St.stickyGroup(a, cands,
                { tol: Math.max(0, settings.windowGap) + 6, aligned: settings.stickyAligned,
                area: area });
        const links = [];
        for (let j = 0; j < cands.length; j++) {
            const c = cands[j];
            if (group[c.id]) links.push({ w: c.w, orig: c.r, req: c.r, link: group[c.id],
                    opacity: c.w.opacity, id: c.id, n: 0 });
            else faded.push({ w: c.w, opacity: c.w.opacity, done: false });
        }
        stickyLinks = links;
        stickyFaded = links.length ? faded : [];
    }
    function stickyLimits(o, orig, area) {
        let minW = 50, minH = 50, maxW = 1e6, maxH = 1e6;
        try {
            if (o.minSize) {
                minW = Math.max(o.minSize.width || 0, Math.min(50, orig.width));
                minH = Math.max(o.minSize.height || 0, Math.min(50, orig.height));
            }
        } catch (e) { D.quiet("MagnetController", "app gives no min size", e); }
        try {
            if (o.maxSize && o.maxSize.width > 0) {
                maxW = o.maxSize.width;
                maxH = o.maxSize.height;
            }
        } catch (e) { D.quiet("MagnetController", "app gives no max size", e); }
        return { minW: minW, minH: minH, maxW: Math.max(minW, maxW), maxH: Math.max(minH, maxH),
                area: area };
    }
    // only a clear, quick back and forth lets go - never a fast pull
    function shakenLoose(cur) {
        const now = Date.now(), px = C.SHAKE_PX, ms = C.SHAKE_WINDOW_MS;
        const turnMs = C.STICKY_TURN_MS;
        return Math.max(M.shakeTimed(stickyShakeW, cur.width, px, now, ms, turnMs),
                        M.shakeTimed(stickyShakeH, cur.height, px, now, ms, turnMs)) >= 3;
    }
    function stickyStep(w, cur) {
        const s0 = dragInfo.resizeStart;
        stickyMoved = {
            l: stickyMoved.l || Math.abs(cur.x - s0.x) >= 1,
            r: stickyMoved.r || Math.abs(cur.x + cur.width - s0.x - s0.width) >= 1,
            t: stickyMoved.t || Math.abs(cur.y - s0.y) >= 1,
            b: stickyMoved.b || Math.abs(cur.y + cur.height - s0.y - s0.height) >= 1
        };
        if (settings.stickyShake && shakenLoose(cur)) { stickyUndo(); return; }
        const area = adapter.areaOf(w);
        for (let i = 0; i < stickyLinks.length; i++) {
            const k = stickyLinks[i];
            const g = St.stickyRect(k.orig, k.link, cur, stickyMoved,
                    stickyLimits(k.w, k.orig, area));
            const changed = g.x !== k.req.x || g.y !== k.req.y || g.width !== k.req.width ||
                    g.height !== k.req.height;
            // a request can get lost while the app is still busy with the last
            // one; send it again every few steps until the window is there
            const behind = !changed && !adapter.sameRect(k.w.frameGeometry, g) &&
                    (++k.n % 3 === 0);
            if (changed || behind) {
                k.req = g;
                k.w.frameGeometry = Qt.rect(g.x, g.y, g.width, g.height);
            }
        }
        if (settings.stickyDim) {
            for (let j = 0; j < stickyFaded.length; j++) {
                const f = stickyFaded[j];
                if (!f.done) { f.done = true;
                        try {
                            f.w.opacity = f.opacity * 0.45;
                        } catch (e) { D.quiet("MagnetController", "window closing", e); } }
            }
        }
    }
    // undo: put the neighbours back (shaken loose)
    // The neighbours follow at most every 8 ms, always with the newest size:
    // the first step at once, the rest when the 8 ms are over.
    property var stickyPending: null
    Timer { id: stickyFrame; interval: C.STICKY_FRAME_MS; onTriggered: magnet.flushSticky() }
    function stickyStepSoon(w, cur) {
        if (stickyFrame.running) { stickyPending = { w: w, cur: cur }; return; }
        stickyStep(w, cur);
        stickyFrame.start();
    }
    function flushSticky() {
        const p = stickyPending;
        stickyPending = null;
        if (p) { stickyStep(p.w, p.cur); stickyFrame.restart(); }
    }

    // the resize is over: neighbours stay where they followed to
    function stickyFinish() { stickyEnd(false); }
    // shaken loose: neighbours go back where they were
    function stickyUndo() { stickyEnd(true); }
    function stickyEnd(undo) {
        stickyFrame.stop();
        if (!undo && stickyPending) { const p = stickyPending; stickyStep(p.w, p.cur); }
        stickyPending = null;
        const settle = [];
        for (let i = 0; i < stickyLinks.length; i++) {
            const k = stickyLinks[i];
            const target = undo ? k.orig : k.req;
            k.w.frameGeometry = Qt.rect(target.x, target.y, target.width, target.height);
            settle.push({ w: k.w, rect: target });
            if (!undo) {
                // a window we snapped stays "snapped" in its new place
                const rec = snaps.byId(k.id);
                if (rec && adapter.sameRect(Qt.rect(k.orig.x, k.orig.y, k.orig.width,
                        k.orig.height), rec.rect))
                    rec.rect = { x: k.req.x, y: k.req.y, width: k.req.width, height: k.req.height };
            }
        }
        for (let j = 0; j < stickyFaded.length; j++) {
            const f = stickyFaded[j];
            if (f.done) { try {
                f.w.opacity = f.opacity;
            } catch (e) { D.quiet("MagnetController", "window closing", e); } }
        }
        stickyLinks = []; stickyFaded = [];
        // make sure every window really ended up where it belongs
        if (settle.length) holder.hold(settle);
    }
    // ------------------------------------------------------------ for DragMachine
    // opts.magnet: the other windows pull at the dragged one
    function beginDrag(w, opts) {
        dragOthers = opts.magnet ? adapter.otherRects(w) : [];
        holdPrev = adapter.rectOf(w.frameGeometry);
        holdState = H.newHold(holdPrev);
        lastMagnet = null;
    }
    // opts.magnet: edges stick to other windows, opts.sticky: neighbours follow
    function beginResize(w, opts) {
        clear();
        if (opts.sticky) stickyStart(w);
        else { stickyLinks = []; stickyFaded = []; }
        // windows that follow the resize are no magnet targets
        const skip = stickyLinks.map(function (k) { return k.w; });
        dragOthers = opts.magnet ? adapter.otherRects(w, skip) : [];
    }
    // one resize step: the edges being pulled stick to other windows
    function resizeStep(w, start, cur) {
        const edges = M.resizedEdges(start, cur);
        if (!holdState) { holdState = H.newHold(start); holdPrev = start; }
        if (!(edges.l || edges.r || edges.t || edges.b)) { lastMagnet = null; return; }
        lastMagnet = H.holdStep(cur, holdPrev, dragOthers, adapter.areaOf(w),
                magnetOptions(), holdState, Date.now(), edges);
        holdPrev = lastMagnet;
    }
    function release() { lastMagnet = null; }               // nothing held right now
    function clear() { lastMagnet = null; holdState = null; holdPrev = null; }
    function forget(w) {
        stickyLinks = stickyLinks.filter(function (k) { return !adapter.sameWin(k.w, w); });
        stickyFaded = stickyFaded.filter(function (f) { return !adapter.sameWin(f.w, w); });
    }

    // the script stops in the middle of a resize: neighbours back, no window
    // left faded
    Component.onDestruction: {
        for (let i = 0; i < stickyLinks.length; i++) {
            const k = stickyLinks[i];
            try {
                k.w.frameGeometry = Qt.rect(k.orig.x, k.orig.y, k.orig.width, k.orig.height);
            } catch (e) { D.quiet("MagnetController", "window closing", e); }
        }
        for (let j = 0; j < stickyFaded.length; j++) {
            const f = stickyFaded[j];
            if (f.done) { try {
                f.w.opacity = f.opacity;
            } catch (e) { D.quiet("MagnetController", "window closing", e); } }
        }
        stickyLinks = []; stickyFaded = [];
    }
}
