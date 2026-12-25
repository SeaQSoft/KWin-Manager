import QtQuick
import ".."
import "../../code/snaptiles.js" as ST
import "../../code/debug.js" as D
import "../../code/shake.js" as SH
import "../../code/constants.js" as C

// Linked resizing fully in sync: while an edge shared by snapped windows is
// dragged, those windows sit in KWin's own tiles. KWin then moves the
// neighbours itself, in the same frame. Let go: the windows leave the tiles,
// keep their new places and the user's own tile layout (Meta+T) comes back.
// Not possible on a screen (windows overlap, outer margin differs from half
// the gap, KWin refuses): false - the script moves the neighbours as before.
QtObject {
    id: sync
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property SnapMemory snaps
    required property Modes modes
    required property Tiler tiling          // its KwinTiles part does the tile work
    required property WindowHolder holder

    property var session: null      // { out, list: [window], start: [rect] }
    readonly property bool busy: !!session

    function wanted() {
        const s = settings;
        return s.stickyEnabled && s.stickySync && !modes.tilingMode && tiling.kwin.available();
    }
    // the snapped windows on w's screen and desktop that still sit in place
    function placed(w) {
        const out = [], list = adapter.stacking();
        for (let i = 0; i < list.length; i++) {
            const o = list[i];
            try {
                if (!o || o.deleted || o.minimized || !o.normalWindow) continue;
                if (w.output && o.output && !adapter.sameOutput(o.output, w.output)) continue;
                if (!adapter.onCurrentDesktop(o)) continue;
                const rec = snaps.get(o);
                if (!rec || !adapter.sameRect(o.frameGeometry, rec.rect)) continue;
                out.push(o);
            } catch (e) { D.quiet("sync tiles", "window closing", e); }
        }
        return out;
    }

    // a resize of w begins: true when KWin's tiles take over the neighbours
    function begin(w) {
        session = null;
        if (!wanted() || !snaps.get(w)) return false;
        const s = settings, pad = Math.round(s.windowGap / 2);
        if (Math.abs(s.edgeMargin - pad) > 1) {
            D.info("sync tiles", "outer margin is not half the gap: the old way");
            return false;
        }
        const wins = placed(w);
        if (!wins.some(function (o) { return adapter.sameWin(o, w); })) return false;
        const rects = wins.map(function (o) { return adapter.rectOf(o.frameGeometry); });
        if (wins.length < 2 || !ST.touching(rects, s.windowGap, 3)) return false;
        const area = adapter.rectOf(adapter.areaOf(w));
        const parts = ST.partition(area, rects, pad, 3);
        if (!parts) { D.info("sync tiles", "windows can not be cut into tiles"); return false; }
        const list = parts.map(function (p) { return p.index >= 0 ? wins[p.index] : null; });
        const rr = parts.map(function (p) {
            return p.index >= 0 ? rects[p.index] : ST.inner(p.box, pad); });
        if (!tiling.kwin.apply(w.output, area, list, rr, pad, true)) {
            tiling.kwin.giveBack(w.output);
            D.info("sync tiles", "KWin did not take the tiles: the old way");
            return false;
        }
        const g = adapter.rectOf(w.frameGeometry);
        session = { out: w.output, list: wins, start: rects, w: w, front: "",
                shakeW: SH.newShake(g.width), shakeH: SH.newShake(g.height) };
        D.info("sync tiles", wins.length + " windows in KWin tiles, " +
                (parts.length - wins.length) + " empty");
        return true;
    }

    // a resize step: a quick shake back and forth lets the neighbours go -
    // they jump back, the window goes on alone (KWin resizes it untiled)
    function step(cur) {
        const ses = session;
        if (!ses) return;
        frontGrowing(ses);
        if (!settings.stickyShake) return;
        const now = Date.now(), px = C.SHAKE_PX, ms = C.SHAKE_WINDOW_MS, turnMs = C.STICKY_TURN_MS;
        if (Math.max(SH.shakeTimed(ses.shakeW, cur.width, px, now, ms, turnMs),
                     SH.shakeTimed(ses.shakeH, cur.height, px, now, ms, turnMs)) < 3) return;
        D.info("sync tiles", "shaken loose");
        session = null;
        const kt = tiling.kwin, back = [];
        ses.list.forEach(function (o, i) {
            if (!o || o.deleted) return;
            kt.release(o);
            if (!adapter.sameWin(o, ses.w)) back.push({ w: o, rect: ses.start[i] });
        });
        kt.giveBack(ses.out);
        back.forEach(function (k) {
            const r = k.rect;
            k.w.frameGeometry = Qt.rect(r.x, r.y, r.width, r.height);
        });
        holder.hold(back);
    }
    // An app shows its old picture until it has drawn the new size: a slow one
    // (a browser) that gets smaller would cover the one growing next to it.
    // The windows whose tiles grow come to the front, so they cover the old
    // picture instead. KWin's tiles change at once, the apps a moment later.
    function frontGrowing(ses) {
        const grow = [];
        ses.list.forEach(function (o, i) {
            try {
                if (!o || o.deleted || !o.tile) return;
                const t = o.tile.absoluteGeometry, s = ses.start[i];
                if (t.width * t.height > s.width * s.height + 2 * (s.width + s.height))
                    grow.push(o);
            } catch (e) { D.quiet("sync tiles", "window closing", e); }
        });
        const key = grow.map(function (o) { return String(o.internalId); }).join(",");
        if (key === ses.front) return;
        ses.front = key;
        grow.forEach(function (o) { adapter.raise(o); });
    }
    // the resize is over (undo: Esc - everything back where it was)
    function done(undo) {
        const ses = session;
        session = null;
        if (!ses) return;
        const kt = tiling.kwin, keep = [];
        ses.list.forEach(function (o, i) {
            if (!o || o.deleted) return;
            keep.push({ w: o, rect: undo ? ses.start[i] : adapter.rectOf(o.frameGeometry) });
        });
        keep.forEach(function (k) { kt.release(k.w); });
        kt.giveBack(ses.out);
        // KWin may put a window back to its size from before the tile: ours win
        keep.forEach(function (k) {
            const r = k.rect;
            k.w.frameGeometry = Qt.rect(r.x, r.y, r.width, r.height);
            const rec = snaps.get(k.w);
            if (rec) snaps.set(k.w, { w: rec.w, h: rec.h,
                    rect: { x: r.x, y: r.y, width: r.width, height: r.height } });
        });
        holder.hold(keep);
    }
}
