import QtQuick
import "../../code/debug.js" as D
import "../../code/constants.js" as C

// Keeps windows where the script put them. Apps answer late, and KWin's own
// maximize/quick tiling can kick in right after a drop – so a placed window
// is looked at a few more times and put back if it moved.
//   hold(list)          [{ w, rect, free }] – checked every few ms for a short while
//                       (free: must also stay out of KWin's tiles)
//   place(w, rect)      one window after a snap; placeDone(w) when that is over
// `adapter` is KWinAdapter.qml.
Item {
    id: holder
    visible: false
    required property KWinAdapter adapter

    signal placeStarting(var w)      // before a new window is held (the old one is let go then)
    signal placeDone(var w)

    property var settleList: []
    property var pendingWin: null
    property rect pendingRect: Qt.rect(0, 0, 0, 0)
    property int reapplyCount: 0
    property real placedAt: 0

    function hold(list) {
        const ids = list.map(function (it) { return String(it.w.internalId); });
        settleList = settleList.filter(function (it) {
            return ids.indexOf(String(it.w.internalId)) < 0; }).concat(list);
        settleTimer.count = 0;
        settleTimer.restart();
    }
    function place(w, rect) {
        placeStarting(w);
        pendingWin = w; pendingRect = rect; reapplyCount = 0; placedAt = Date.now();
        reapplyTimer.restart();
    }
    // stop holding (w: only if it is that window; no w: whatever is held)
    function cancel(w) {
        if (!pendingWin || (w && !adapter.sameWin(pendingWin, w))) return;
        reapplyTimer.stop();
        finish();
    }
    // w is grabbed by the user: nothing may pull it back any more
    function release(w) {
        cancel(w);
        settleList = settleList.filter(function (f) { return !adapter.sameWin(f.w, w); });
        if (!settleList.length) settleTimer.stop();
    }
    function forget(w) {
        cancel(w);
        settleList = settleList.filter(function (f) { return !adapter.sameWin(f.w, w); });
    }
    function maximizedByUser(w) {
        try {
            return w.maximizeMode === 3 && Date.now() - placedAt > C.HOLD_USER_MS;
        } catch (e) { return false; }
    }
    function finish() {
        const w = pendingWin;
        pendingWin = null;
        placeDone(w);
    }

    Timer {
        id: settleTimer
        property int count: 0
        interval: C.SETTLE_MS
        repeat: true
        onTriggered: {
            const list = holder.settleList;
            let off = 0, free = false;
            for (let i = 0; i < list.length; i++) {
                const it = list[i];
                try {
                    // a window that has to stay out of KWin's tiles: KWin may
                    // put it back into its tile a moment later - take it out again
                    if (it.free) {
                        free = true;
                        if (it.w.tile) { holder.adapter.leaveTile(it.w); off++; }
                    }
                    const r = Qt.rect(it.rect.x, it.rect.y, it.rect.width, it.rect.height);
                    if (!holder.adapter.sameRect(it.w.frameGeometry, r)) {
                        it.w.frameGeometry = r;
                        off++;
                    }
                } catch (e) { D.quiet("WindowHolder", "window closing", e); }
            }
            ++count;
            const done = off === 0 && (!free || count >= C.SETTLE_FREE_ROUNDS);
            if (done || count >= C.SETTLE_TRIES) { stop(); holder.settleList = []; }
        }
    }
    Timer {
        id: reapplyTimer
        interval: C.PLACE_AGAIN_MS
        repeat: true
        onTriggered: {
            const w = holder.pendingWin;
            if (!w) { stop(); return; }
            // KWin's own maximize comes at once; a maximize later than that is
            // the user's: let go, never pull it back
            if (holder.maximizedByUser(w)) { stop(); holder.finish(); return; }
            try {
                if (!holder.adapter.sameRect(w.frameGeometry, holder.pendingRect)) {
                    if (w.maximizable) w.setMaximize(false, false);
                    w.frameGeometry = holder.pendingRect;
                }
            } catch (e) { stop(); holder.finish(); return; }
            if (++holder.reapplyCount < C.PLACE_AGAIN_TRIES) return;
            stop();
            // still not where it belongs: tell the journal which app refused
            try {
                if (!holder.adapter.sameRect(w.frameGeometry, holder.pendingRect))
                    D.error("place", "could not place " + w.resourceClass + " wanted " +
                            JSON.stringify(holder.pendingRect) + " got " +
                            JSON.stringify(holder.adapter.rectOf(w.frameGeometry)) +
                            " min " + JSON.stringify(w.minSize), null);
            } catch (e) { D.quiet("WindowHolder", "log line only", e); }
            holder.finish();
        }
    }
}
