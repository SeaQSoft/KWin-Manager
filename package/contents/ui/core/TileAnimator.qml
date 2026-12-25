import QtQuick
import ".."
import "../../code/debug.js" as D
import "../../code/ease.js" as Ease

// Tiling animation: the size changes once, only the position glides
// (with the curve chosen under General → Motion).
// `tiler` is Tiler.qml.
Item {
    visible: false
    id: animator
    required property Tiler tiler

    // ---------------------------------------------------------- animation
    // Apps redraw slowly when their size changes every frame – that made the
    // windows wobble. So the size changes once, right away, and only the
    // position glides (ease out). The edge that moves least stays put at the
    // start, so the window does not first jump somewhere else.
    property var anims: ({})
    function animate(w, to) {
        const g = w.frameGeometry;
        let sx = g.x, sy = g.y;
        if (Math.round(g.width) !== to.width || Math.round(g.height) !== to.height) {
            sx = to.x >= g.x ? g.x : g.x + g.width - to.width;
            sy = to.y >= g.y ? g.y : g.y + g.height - to.height;
            // never start further away than the target is
            sx = Math.round(Math.min(Math.max(sx, Math.min(g.x, to.x)), Math.max(g.x, to.x)));
            sy = Math.round(Math.min(Math.max(sy, Math.min(g.y, to.y)), Math.max(g.y, to.y)));
            w.frameGeometry = Qt.rect(sx, sy, to.width, to.height);
        }
        if (sx === to.x && sy === to.y) { delete anims[tiler.key(w)]; return; }
        anims[tiler.key(w)] = { w: w, from: { x: sx, y: sy }, to: to, t0: Date.now() - 16 };
        if (!animTimer.running) { animStep(); animTimer.start(); }
    }
    function animStep() {
        const now = Date.now(), dur = Math.max(1, tiler.cfg.tileAnimMs);
        let left = 0;
        for (const id in anims) {
            const a = anims[id];
            const p = Math.min(1, (now - a.t0) / dur);
            const e = Ease.at(tiler.cfg.motionCurve, p);
            try {
                if (a.w.deleted) { delete anims[id]; continue; }
                if (p >= 1) { a.w.frameGeometry = a.to; delete anims[id]; continue; }
                a.w.frameGeometry = Qt.rect(Math.round(a.from.x + (a.to.x - a.from.x) * e),
                                            Math.round(a.from.y + (a.to.y - a.from.y) * e),
                                            a.to.width, a.to.height);
                left++;
            } catch (err) { delete anims[id]; }
        }
        if (!left) animTimer.stop();
    }
    // one step per frame, in time with the screen (not a fixed 16 ms timer)
    FrameAnimation { id: animTimer; onTriggered: animator.animStep() }
    // jump every running glide to its end (no window is left half way)
    // w is grabbed by the user: its glide stops where it is
    function stopFor(w) { delete anims[tiler.key(w)]; }
    function finishAnims() {
        for (const id in anims) {
            try {
                if (!anims[id].w.deleted) anims[id].w.frameGeometry = anims[id].to;
            } catch (e) { D.quiet("TileAnimator", "window closing", e); }
        }
        anims = ({});
        animTimer.stop();
    }
    // the script stops: every window where it was going, none half way
    Component.onDestruction: finishAnims()
}
