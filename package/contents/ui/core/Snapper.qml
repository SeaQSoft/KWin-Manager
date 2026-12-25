import QtQuick
import "../../code/debug.js" as D

// Puts a window into a place (bar zone, screen edge, key) and remembers its
// free size, so it gets that size back when it is pulled out again.
QtObject {
    id: snapper
    required property KWinAdapter adapter
    required property SnapMemory snaps
    required property WindowHolder holder

    // pre: the size before the drag (default: the size it gets now)
    function snap(w, r, pre) {
        // (also KWin's own quick-maximize, which does not fill the area exactly)
        try {
            if (w.maximizable) w.setMaximize(false, false);
        } catch (e) { D.error("snapper", "could not restore before snapping", e); }
        const rect = adapter.placeWindow(w, r);
        pre = pre || { w: rect.width, h: rect.height };
        snaps.set(w, { w: pre.w, h: pre.h,
                rect: { x: rect.x, y: rect.y, width: rect.width, height: rect.height } });
        // KWin's own top-edge maximize or quick tiling can kick in right after
        // the drop. Re-apply our geometry a few times to win that race.
        holder.place(w, rect);
    }
}
