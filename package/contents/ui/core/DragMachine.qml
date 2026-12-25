import QtQuick
import ".."
import "../../code/geometry.js" as G
import "../../code/debug.js" as D
import "../../code/constants.js" as C
import "../../code/cancel.js" as X
import "../../code/dragstate.js" as DS
// Moving and resizing windows. What the pointer is doing is decided by the
// state machine in code/dragstate.js; this file turns KWin's signals into its
// events and carries out the actions it returns (snap bar, screen edge, swap,
// magnet, tiling on drop). Holding placed windows: WindowHolder.qml.
Item {
    visible: false
    id: drag
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property Modes modes
    required property ScreenState screen
    required property SnapMemory snaps
    required property MagnetController magnet
    required property SnapBarController bar
    required property EdgeController edges
    required property SwapController swap
    required property Tiler tiling
    required property PickerController picker
    // ---------------------------------------------------------- the state
    property var st: DS.initial()
    // "idle", "moving", "resizing" or "placing" (see code/dragstate.js)
    readonly property string phase: st.phase
    onPhaseChanged: D.info("drag", "phase " + phase)

    function idOf(w) { try { return w ? String(w.internalId) : ""; } catch (e) { return ""; } }
    // one event into the state machine, then its actions in order
    function send(type, w, r) {
        const res = DS.next(st, { type: type, win: idOf(w) });
        st = res.state;
        for (let i = 0; i < res.act.length; i++) run(res.act[i], w, r);
    }
    function run(action, w, r) {
        switch (action) {
        case "beginDrag": beginDrag(w); break;
        case "updateDrag": dragStep(w, r); break;
        case "finishDrag": dropped(w); break;
        case "endDrag": endDrag(); break;
        case "beginResize": resizer.begin(w); break;
        case "updateResize": resizer.step(w, r); break;
        case "finishResize": resizer.done(w); break;
        case "endResize": resizer.end(false); break;
        case "cancelPlace": holder.cancel(null); break;
        default: D.error("drag", "unknown action " + action, null);
        }
    }

    // ---------------------------------------------------------- KWin's signals
    function onMoveStarted(w) {
        if (!w || !adapter.isEligible(w)) return;
        handOver(w);
        // Some clients report the move flag only a moment after the start
        // signal; everything that is not a resize is treated as a move.
        if (w.resize && !w.move) { if (resizeWanted(w)) send("resizeStart", w); return; }
        if (dragWanted(w)) send("moveStart", w);
    }
    // the user has the window now: nothing of ours may pull it back - also
    // when no feature wants this drag (e.g. only keys on, Meta+Arrow just now)
    function handOver(w) {
        holder.release(w);                // not placed again after a snap
        swap.release(w);                  // not glided to where a swap sent it
        tiling.animator.stopFor(w);       // not animated into a tile
    }
    function onStepped(w, r) { send("step", w, r); }
    function onMoveFinished(w) { send("finish", w); }
    function forget(w) { send("closed", w); holder.forget(w); }      // a window is gone
    function modeChanged() { send("modeChanged", null); }

    // is there anything to do for this drag / resize at all?
    function dragWanted(w) {
        const cfg = settings;
        return modes.snapOn || modes.edgeOn || cfg.magnetEnabled || tiling.isTiled(w) ||
                (cfg.swapEnabled && cfg.swapDrag);
    }
    function resizeWanted(w) {
        const cfg = settings;
        return (cfg.magnetEnabled && cfg.magnetResize) || cfg.stickyEnabled ||
                tiling.isTiled(w);
    }

    // ---------------------------------------------------------- holding windows
    WindowHolder {
        id: holderPart
        adapter: drag.adapter
        onPlaceStarting: (w) => drag.send("placeStart", w)
        onPlaceDone: (w) => drag.send("placeDone", w)
    }
    property alias holder: holderPart
    property alias pendingWin: holderPart.pendingWin
    function hold(list) { holder.hold(list); }
    function placeAgain(w, rect) { holder.place(w, rect); }
    function cancelPlaceAgain(w) { holder.cancel(w); }
    function retileLate() { tilerLate.restart(); }

    // what is known about the drag right now (the features read it)
    DragContext { id: ctx }
    property alias info: ctx
    property alias dragWin: ctx.dragWin
    WindowHooks {
        id: hooksPart
        drag: drag; tiling: drag.tiling; swap: drag.swap; magnet: drag.magnet
        snaps: drag.snaps; screen: drag.screen
    }
    property alias hooks: hooksPart
    ResizeFlow {
        id: resizer
        settings: drag.settings; adapter: drag.adapter; magnet: drag.magnet
        tiling: drag.tiling; holder: holderPart; dragInfo: ctx; syncTiles: syncPart
    }
    SnapTiles {
        id: syncPart
        settings: drag.settings; adapter: drag.adapter; snaps: drag.snaps; modes: drag.modes
        tiling: drag.tiling; holder: holderPart
    }
    property alias syncTiles: syncPart
    property alias resizer: resizer
    property alias dragStartSize: ctx.dragStartSize
    property alias dragOrig: ctx.dragOrig
    property alias dragRect: ctx.dragRect
    property alias dragSnapRec: ctx.dragSnapRec
    property alias dragTiled: ctx.dragTiled
    property alias dragStartPos: ctx.dragStartPos
    property alias dragStartOutput: ctx.dragStartOutput
    property alias resizeWin: ctx.resizeWin
    property alias resizeStart: ctx.resizeStart
    property alias resizeLast: ctx.resizeLast

    // ---------------------------------------------------------- moving
    // geometry KWin reports with the step; frameGeometry can lag behind on Wayland
    function stepRect(w, r) {
        if (r && r.width > 0 && r.height > 0) return G.rect(r.x, r.y, r.width, r.height);
        return adapter.rectOf(w.frameGeometry);
    }
    function dragStep(w, r) {
        followCursor();             // swapping is judged below, after the magnet
        const busy = edges.edgePending !== "" || bar.zoneHovered || !!swap.swapTarget ||
                swap.pushingOnto() || dragTiled;
        const cur = stepRect(w, r);
        // while dragged the window has its free size (KWin un-maximizes on the
        // first step): that is the size it gets back when pulled out of a snap
        if (cur.width !== dragStartSize.w || cur.height !== dragStartSize.h)
            dragStartSize = { w: cur.width, h: cur.height };
        if (settings.magnetEnabled && !busy) magnet.applyMagnet(w,
                { l: true, r: true, t: true, b: true }, cur);
        else magnet.release();
        // swapping judges the place you see, after the magnet
        dragRect = magnet.lastMagnet || cur;
        swap.updateSwap(adapter.cursor(), swapBlocked());
    }
    // a bar zone or a screen edge in reach: they win, nothing swaps
    function swapBlocked() { return edges.busy || bar.zoneHovered; }
    function beginDrag(w) {
        picker.dismiss();                 // a new drag ends the Window Picker
        const tiled = tiling.isTiled(w);
        const cfg = settings;
        const swapping = cfg.swapEnabled && cfg.swapDrag;
        holder.cancel(null);              // a held window is let go once anything is dragged
        bar.stopDemo();
        dragTiled = tiled;
        dragOrig = adapter.rectOf(w.frameGeometry);
        dragRect = dragOrig;
        swap.reset();
        takeOutOfSnap(w, tiled);
        dragWin = w;
        adapter.beginDrag(w);
        dragStartPos = { x: adapter.cursor().x, y: adapter.cursor().y };
        dragStartOutput = adapter.outputAt(adapter.cursor());
        screen.refreshScreen(dragStartOutput);
        prepareHelpers(w, tiled);
        // the see-through overlay only when it has something to show
        if (modes.snapOn || (modes.edgeOn && cfg.edgePreview) || (swapping && cfg.swapPreview))
            bar.overlayShow();
        updateDrag();
    }

    // A snapped window gets its old size back once you pull it out again;
    // the cursor keeps the same relative spot on the title bar.
    function takeOutOfSnap(w, tiled) {
        const id = String(w.internalId), rec = snaps.byId(id), fg = w.frameGeometry;
        const inPlace = !!rec && adapter.sameRect(fg, rec.rect);
        dragSnapRec = inPlace ? rec : null;
        dragStartSize = { w: fg.width, h: fg.height };
        if (inPlace && settings.restoreSize && !tiled && !modes.tilingMode) {
            const c = adapter.cursor();
            const ratio = (c.x - fg.x) / Math.max(1, fg.width);
            w.frameGeometry = Qt.rect(Math.round(c.x - rec.w * ratio), fg.y, rec.w, rec.h);
            dragStartSize = { w: rec.w, h: rec.h };
        }
        snaps.removeId(id);
    }

    // what the magnet, the screen edges and the snap bar need during the drag
    function prepareHelpers(w, tiled) {
        magnet.beginDrag(w, { magnet: settings.magnetEnabled && !tiled });
        edges.beginDrag(w);
        bar.resetHover();
    }
    function dragCancelled(w) {          // Esc (code/cancel.js): window back, cursor not
        return X.dragCancelled(adapter.rectOf(w.frameGeometry), dragOrig, dragRect,
                adapter.cursor(), dragStartPos, C.CANCEL_PX, C.SAME_RECT_PX);
    }
    function dropped(w) {
        if (dragCancelled(w)) { const t = dragTiled; endDrag(); if (t) tiling.schedule(); return; }
        const li = bar.hoverLayout, zi = bar.hoverZone;
        const ag = screen.areaGeo, area = Qt.rect(ag.x, ag.y, ag.width, ag.height);
        const z = (modes.snapOn && bar.barState === 2 && zi >= 0 && li >= 0 &&
                li < bar.barLayouts.length) ? bar.barLayouts[li].zones[zi] : null;
        const plan = !z && edges.edgeActive ? edges.edgePlan(edges.edgeActive) : null;
        const mag = settings.magnetEnabled ? magnet.lastMagnet : null;
        const target = swap.confirmSwap(w, swapBlocked());
        const tiled = dragTiled;
        endDrag();
        if (z || plan) {
            // a tiled window dropped on the bar or an edge leaves the tiling
            if (tiled) tiling.floatByHand(w);
            if (z) bar.snapWindow(w, z, area); else edges.applyPlan(w, plan);
            picker.offer(w, z ? picker.zonesOf(bar.barLayouts[li], area) : null,
                    !!plan && plan.kind === "max");
        }
        else if (target) swap.swapPlaces(w, target, dragOrig, dragSnapRec);
        else if (tiled) tiling.schedule();
        else if (mag &&
                !adapter.sameRect(w.frameGeometry, mag)) w.frameGeometry = Qt.rect(mag.x, mag.y,
                mag.width, mag.height);
    }
    function endDrag() {
        dragWin = null;
        lastUpdate = null;
        dragRect = null;
        adapter.endDrag();
        dragTiled = false;
        swap.reset();
        dragStartPos = null; dragStartOutput = null;
        bar.stopTimers();
        edges.endDrag();
        magnet.release();
        bar.resetHover();
        bar.closeSoon();
    }
    // ------------------------------------------------------- drag tracking
    // KWin reports a move twice (cursor moved, window stepped): the work is
    // done once per position and frame
    property var lastUpdate: null
    // the cursor moved: screen, edges, snap bar and the swap target follow it
    function updateDrag() {
        if (followCursor()) swap.updateSwap(adapter.cursor(), swapBlocked());
    }
    // screen, edges and snap bar follow the cursor (false: nothing new to do)
    function followCursor() {
        if (!dragWin && !bar.demoMode) return false;
        const p = adapter.cursor(), now = Date.now(), lu = lastUpdate;
        if (lu && lu.x === p.x && lu.y === p.y && now - lu.t < 16) return false;
        lastUpdate = { x: p.x, y: p.y, t: now };
        const out = adapter.outputAt(p);
        if (!adapter.sameOutput(out, screen.curOutput)) screen.refreshScreen(out);
        const edge = dragWin && modes.edgeOn ? edges.currentEdge(p) : "";
        edges.setEdge(edge);
        if (modes.snapOn || bar.demoMode) bar.updateBar(p, edge);
        return true;
    }
    Timer {                       // apps place their new windows a moment after they appear
        id: tilerLate
        interval: C.LATE_RETILE_MS
        onTriggered: tiling.retile()
    }
}
