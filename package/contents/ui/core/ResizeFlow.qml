import QtQuick
import ".."
import "../../code/geometry.js" as G
import "../../code/constants.js" as C
import "../../code/cancel.js" as X

// Resizing a window by hand: the magnet and the sticky edges take part. A
// tiled window belongs to the tiling: no magnet, no sticky neighbours - the
// others are arranged anew once it is let go. Esc puts everything back.
// What is known about the resize lives in `dragInfo` (DragContext).
QtObject {
    id: flow
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property MagnetController magnet
    required property Tiler tiling
    required property WindowHolder holder
    required property DragContext dragInfo
    required property SnapTiles syncTiles      // KWin's tiles move the neighbours in sync

    // geometry KWin reports with the step; frameGeometry can lag behind on Wayland
    function stepRect(w, r) {
        if (r && r.width > 0 && r.height > 0) return G.rect(r.x, r.y, r.width, r.height);
        return adapter.rectOf(w.frameGeometry);
    }
    function begin(w) {
        const cfg = settings, ctx = dragInfo;
        const tiled = tiling.isTiled(w);
        ctx.resizeWin = w;
        ctx.resizeStart = adapter.rectOf(w.frameGeometry);
        ctx.resizeLast = null;
        const synced = !tiled && syncTiles.begin(w);
        const mag = cfg.magnetEnabled && cfg.magnetResize && !tiled && !synced;
        magnet.beginResize(w, { magnet: mag, sticky: cfg.stickyEnabled && !tiled && !synced });
    }
    function step(w, r) {
        const ctx = dragInfo;
        if (!ctx.resizeStart) return;
        const cur = stepRect(w, r);
        ctx.resizeLast = cur;
        if (syncTiles.busy) { syncTiles.step(cur); return; }   // KWin moves the neighbours
        // The window being resized belongs to KWin until the button is let go;
        // the magnet result is only applied then. The neighbours follow live.
        if (settings.magnetEnabled && settings.magnetResize &&
                !tiling.isTiled(w)) magnet.resizeStep(w, ctx.resizeStart, cur);
        if (magnet.stickyLinks.length) magnet.stickyStepSoon(w, cur);
        else if (tiling.isTiled(w)) tiling.liveResize(w, cur);
    }
    function done(w) {
        const ctx = dragInfo;
        if (X.resizeCancelled(adapter.rectOf(w.frameGeometry), ctx.resizeStart, ctx.resizeLast,
                C.SAME_RECT_PX)) { end(true); return; }        // Esc: all back, nothing kept
        if (syncTiles.busy) { syncTiles.done(false); clear(); return; }
        const m = magnet.lastMagnet;
        const held = m && !adapter.sameRect(ctx.resizeLast || w.frameGeometry, m);
        if (held) {
            w.frameGeometry = Qt.rect(m.x, m.y, m.width, m.height);
            if (magnet.stickyLinks.length) magnet.stickyStep(w, m);
        }
        magnet.stickyFinish();
        if (held) holder.hold([{ w: w, rect: m }]);
        if (tiling.isTiled(w)) tiling.resized(w, held ? m :
                adapter.rectOf(ctx.resizeLast || w.frameGeometry));
        clear();
    }
    // the resized window went away in the middle (undo: Esc, neighbours go back)
    function end(undo) {
        if (syncTiles.busy) syncTiles.done(undo);
        else if (undo) magnet.stickyUndo(); else magnet.stickyFinish();
        clear();
    }
    function clear() {
        const ctx = dragInfo;
        ctx.resizeWin = null; ctx.resizeStart = null; ctx.resizeLast = null;
        magnet.clear();
    }
}
