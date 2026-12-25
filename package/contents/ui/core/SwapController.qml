import QtQuick
import ".."
import "../../code/debug.js" as D
import "../../code/swap.js" as S
import "../../code/constants.js" as C
import "../../code/edges.js" as E
import "../../code/layouts.js" as L

// Swapping windows, two ways: drag a window onto another one and let go, or a
// key swaps the active window with its neighbour in that direction.
// Both modes work the same: let go anywhere over the other window and the two
// trade places at once. Tiled windows trade their tiles; free windows trade
// their places, cleaned up to the exact half/quarter when they sat close to one.
// Mode 1 can ask for more (swapOwnDepth): the dragged window has to cover a
// set share of the other one. The preview shows exactly when a drop would swap.
Item {
    id: swap
    visible: false
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property SnapMemory snaps
    required property Modes modes
    required property DragContext dragInfo
    required property WindowHolder holder
    required property PreviewState preview
    required property MagnetController magnet
    required property Tiler tiling
    required property GlideLink motion        // Glide on: the compositor animates
    property var swapCandidate: null         // window under the cursor that could trade places
    property var swapTarget: null            // ... same, shown in the preview
    // Mode 1: held over a window for swapHoldMs, it is laid on top of it instead.
    // Quick = "swap", waiting = "lay it over". Again only after leaving that window.
    property var layOver: null
    function holdsOff() { return settings.swapHoldOff && !dragInfo.dragTiled; }
    Timer {
        id: holdOffTimer
        interval: Math.max(200, swap.settings.swapHoldMs)
        onTriggered: if (swap.swapCandidate && swap.holdsOff()) {
            D.info("swap", "held long enough: lay it over, no swap");
            swap.layOver = swap.swapCandidate;
            swap.swapCandidate = null;
            swap.setSwapTarget(null);
        }
    }

    // a window that may trade places with the dragged one at point p, or null
    // (why not: in the journal with debugLog=true)
    function swapTargetAt(p) {
        if (!dragInfo.dragWin) return null;
        const o = adapter.windowAt(p, dragInfo.dragWin);
        if (!o || !adapter.isEligible(o) || adapter.sameWin(o, dragInfo.dragWin)) return null;
        const startOut = dragInfo.dragStartOutput;
        if (startOut && o.output && !adapter.sameOutput(o.output, startOut)) {
            D.info("swap", "other screen");
            return null;
        }
        if (adapter.isMaximized(o, adapter.areaOf(o))) {
            D.info("swap", "target is maximized");
            return null;
        }
        const g = o.frameGeometry;
        if (S.samePlace(g, dragInfo.dragOrig)) return null;           // its own start place
        // the dragged window lay on top of this one: nothing to trade
        if (S.stacked(dragInfo.dragOrig, g, C.SWAP_STACKED_SHARE)) {
            D.info("swap", "windows were stacked");
            return null;
        }
        if (!S.isOver(p, g)) return null;
        // mode 1 with its own sensitivity: the window has to cover enough of the other
        const cfg = settings;
        if (!dragInfo.dragTiled && cfg.swapOwnDepth) {
            const seen = dragInfo.dragRect || adapter.rectOf(dragInfo.dragWin.frameGeometry);
            const cov = Math.round(S.coverage(seen, g) * 100);
            if (cov < cfg.swapDepth) return null;
            if (!adapter.sameWin(o, swapTarget))
                D.info("swap", "ready: " + o.resourceClass + " covered " + cov + "% (needs " +
                        cfg.swapDepth + "%)");
        }
        return o;
    }

    // mode 1 with own sensitivity: the cursor is over another window, so the
    // magnet must not keep the dragged one off it
    function pushingOnto() {
        const cfg = settings;
        if (!cfg.swapEnabled || !cfg.swapDrag || !cfg.swapOwnDepth) return false;
        if (!dragInfo.dragWin) return false;
        const o = adapter.windowAt(adapter.cursor(), dragInfo.dragWin);
        return !!o && adapter.isEligible(o);
    }

    // allowed right now? (switches on, moved enough, and not `blocked` - the
    // drag machine says so while a bar zone or a screen edge is in reach)
    function allowedAt(p, blocked) {
        const cfg = settings;
        if (!cfg.swapEnabled || !cfg.swapDrag || blocked) return false;
        return S.movedEnough(p, dragInfo.dragStartPos);
    }

    // while dragging: follow the window under the cursor (for the preview)
    function updateSwap(p, blocked) {
        if (!dragInfo.dragWin) return;
        let t = allowedAt(p, blocked) ? swapTargetAt(p) : null;
        if (layOver) {
            const under = adapter.windowAt(p, dragInfo.dragWin);
            if (adapter.sameWin(under, layOver)) t = null;            // still over it
            else layOver = null;                                    // left it: may swap again
        }
        if (adapter.sameWin(t, swapCandidate) || (!t && !swapCandidate)) {
            if (swapTarget) showPreview();                   // follow it live
            return;
        }
        // the preview shows up the moment letting go would swap - not earlier
        swapCandidate = t;
        if (t && holdsOff()) holdOffTimer.restart(); else holdOffTimer.stop();
        setSwapTarget(t);
    }


    // a window is gone
    function forget(w) {
        if (adapter.sameWin(swapCandidate, w) || adapter.sameWin(swapTarget, w)) {
            swapCandidate = null; setSwapTarget(null);
        }
    }
    function reset() {
        holdOffTimer.stop();
        layOver = null;
        swapCandidate = null;
        swapTarget = null;
        preview.drop("swap");
    }
    // the swap target is the preview's (shown only if the user wants it)
    function showPreview() {
        if (!swapTarget) { preview.drop("swap"); return; }
        preview.want("swap", settings.swapPreview ? adapter.rectOf(swapTarget.frameGeometry)
                : null);
    }

    // on drop: the window under the cursor right now – no waiting needed
    function confirmSwap(w, blocked) {
        const p = adapter.cursor();
        if (!allowedAt(p, blocked)) { D.info("swap",
                "not allowed here (switch off, hardly moved or edge/bar)"); return null; }
        const t = swapTargetAt(p);
        if (!t) { D.info("swap", "no other window under the cursor"); return null; }
        if (adapter.sameWin(t, layOver) || (holdsOff() && !adapter.sameWin(t, swapTarget))) {
            D.info("swap", "laid over, no swap"); return null; }
        if (adapter.sameWin(t, w)) return null;
        D.info("swap", w.resourceClass + " <-> " + t.resourceClass);
        return t;
    }

    function setSwapTarget(t) {
        if (t === swapTarget || (t && adapter.sameWin(t, swapTarget))) return;
        swapTarget = t;
        if (t) magnet.release();
        showPreview();
    }

    // a goes to b's place, b to `aRect` (where a was before the drag)
    function swapPlaces(a, b, aRect, aRec) {
        if (!a || !b || adapter.sameWin(a, b)) return;
        let ra = aRect || adapter.rectOf(a.frameGeometry), rb = adapter.rectOf(b.frameGeometry);
        const ta = tiling.isTiled(a), tb = tiling.isTiled(b);
        // every swap moves the same way in both modes: "Animate windows" decides,
        // and with Glide on the compositor does the gliding
        const glide = settings.tileAnimate && !motion.active;
        if (ta && tb) { tiling.actions.swap(a, b, glide); return; }
        if (tb) { tiling.actions.replace(a, b, glide); moveTo(b, ra); return; }
        if (ta) { tiling.actions.replace(b, a, glide); moveTo(a, rb); return; }
        const ka = String(a.internalId), kb = String(b.internalId);
        const recA = aRec || snapRecord(ka, ra), recB = snapRecord(kb, rb);
        // a place close to a half or quarter becomes exactly that place
        const pa = cleanPlace(recA ? recA.rect : ra, a), pb = cleanPlace(recB ? recB.rect : rb, b);
        moveTo(b, pa);
        moveTo(a, pb);
        checkLater([{ w: a, r: pb }, { w: b, r: pa }]);
        ra = pa; rb = pb;
        // a snapped place stays snapped for the window that moves in
        snaps.removeId(ka); snaps.removeId(kb);
        if (recB) snaps.setId(ka, { w: recA ? recA.w : ra.width, h: recA ? recA.h : ra.height,
                rect: plain(rb) });
        if (recA) snaps.setId(kb, { w: recB ? recB.w : rb.width, h: recB ? recB.h : rb.height,
                rect: plain(ra) });
    }

    // a moment later: did both windows really get there? (always in the journal)
    property var checks: []
    function checkLater(list) { checks = list; checkTimer.restart(); }
    Timer {
        id: checkTimer
        interval: C.SWAP_CHECK_MS
        onTriggered: {
            const list = swap.checks;
            swap.checks = [];
            for (let i = 0; i < list.length; i++) {
                const c = list[i];
                try {
                    if (c.w.deleted) continue;
                    if (swap.adapter.sameRect(c.w.frameGeometry, c.r)) {
                        D.info("swap", String(c.w.resourceClass) + " arrived");
                        continue;
                    }
                    D.error("swap", String(c.w.resourceClass) + " did not move: wanted " +
                            JSON.stringify(swap.plain(c.r)) + " got " +
                            JSON.stringify(swap.adapter.rectOf(c.w.frameGeometry)) +
                            " tile " + (c.w.tile ? "yes" : "no"), null);
                } catch (e) { D.quiet("SwapController", "log line only", e); }
            }
        }
    }

    // the exact half, quarter or full area when r is close to one, else r
    readonly property var placeNames: ["max", "left", "right", "top", "bottom",
        "tl", "tr", "bl", "br"]
    function cleanPlace(r, w) {
        const cfg = settings;
        let area = null;
        try { area = adapter.rectOf(adapter.areaOf(w)); } catch (e) { return r; }
        const zones = placeNames.map(function (n) {
            return L.targetRect(area, E.zoneFor(n), cfg.windowGap, cfg.edgeMargin); });
        return S.toAreaEdges(S.cleanPlace(r, zones, C.SWAP_CLEAN_TOL), area, cfg.edgeMargin,
                C.SWAP_CLEAN_TOL);
    }

    // the "snapped" record of a window, if it still sits on that place
    function snapRecord(id, r) {
        const rec = snaps.byId(id);
        return rec && adapter.sameRect(Qt.rect(r.x, r.y, r.width, r.height), rec.rect) ? rec :
                null;
    }
    function plain(r) { return { x: r.x, y: r.y, width: r.width, height: r.height }; }

    // Move w to r - gliding when "Animate swapping" is on (as long as the
    // tiling animation lasts), else at once - and keep it there for a moment
    // (apps sometimes answer late).
    function moveTo(w, r) {
        const rc = adapter.wholeRect(r);
        const wasTiled = !!w.tile;
        adapter.freeWindow(w);
        const cfg = settings;
        const glides = cfg.tileAnimate && !motion.active && cfg.tileAnimMs > 0;
        D.info("swap", String(w.resourceClass) + (glides ? " glides " : " jumps ") +
                cfg.tileAnimMs + " ms" + (wasTiled ? ", out of a KWin tile" : ""));
        if (!glides) {
            w.frameGeometry = rc;
            hold([{ w: w, rect: rc, free: wasTiled }]);
            return;
        }
        // Out of a KWin tile KWin first sets the window back to its own size;
        // the glide starts a moment later from there, so the two do not fight.
        if (wasTiled) Qt.callLater(function () { glide(w, rc); });
        else glide(w, rc);
        held.push({ w: w, rect: rc, free: wasTiled });
        holdTimer.interval = cfg.tileAnimMs + 40;
        holdTimer.restart();
    }
    function glide(w, rc) {
        if (!w || w.deleted) return;                                     // closed meanwhile
        if (adapter.sameWin(dragInfo.dragWin, w)) {                      // grabbed meanwhile
            D.info("swap", String(w.resourceClass) + ": no glide, window is held by a drag");
            return;
        }
        tiling.animator.animate(w, rc);
    }
    function hold(list) { holder.hold(list); }
    property var held: []
    // w is grabbed by the user: it is not held where a swap put it any more
    function release(w) {
        held = held.filter(function (it) { return !adapter.sameWin(it.w, w); });
        if (!held.length) holdTimer.stop();
    }
    Timer {
        id: holdTimer
        onTriggered: { const l = swap.held; swap.held = []; swap.hold(l); }
    }

    // ------------------------------------------------------------ by key
    SwapByKey {
        id: byKey
        swap: swap; adapter: swap.adapter; modes: swap.modes; tiling: swap.tiling
    }
    function swapDirection(dir) { byKey.swapDirection(dir); }
    function neighbourIn(w, dir) { return byKey.neighbourIn(w, dir); }
}
