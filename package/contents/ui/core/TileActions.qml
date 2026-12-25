import QtQuick
import ".."
import "../../code/i18n.js" as I

// What the tiling keys do: swap, main window, order, float, layout, sizes.
// `tiler` is Tiler.qml.
QtObject {
    id: actions
    required property Tiler tiler

    // ------------------------------------------------------------ actions
    // animate: see Tiler.retile (a swap follows "Animate windows")
    function swap(a, b, animate) {
        const ia = tiler.indexOf(a), ib = tiler.indexOf(b);
        if (ia < 0 || ib < 0) return false;
        const o = tiler.order.slice();
        o[ia] = tiler.key(b); o[ib] = tiler.key(a);
        tiler.setOrder(o);
        tiler.retile(animate);
        return true;
    }
    // a takes b's place in the order, b floats where a was
    function replace(a, b, animate) {
        const ib = tiler.indexOf(b);
        if (ib < 0) return;
        const o = tiler.order.slice();
        o[ib] = tiler.key(a);
        tiler.setOrder(o.filter(function (x, i) { return x !== tiler.key(a) || i === ib; }));
        const f = Object.assign({}, tiler.floating); delete f[tiler.key(a)]; f[tiler.key(b)] = true;
        tiler.setFloatingMap(f);
        tiler.retile(animate);
    }
    function promote(w) {
        if (!tiler.isTiled(w)) return;
        const id = tiler.key(w);
        const list = tiler.windowsOn(tiler.outputKey(w));
        if (!list.length) return;
        const first = tiler.key(list[0]);
        if (first === id) {
            // already main: swap with the next one, like the classic tilers
            if (list.length > 1) swap(w, list[1]);
            return;
        }
        swap(w, list[0]);
    }
    // one step forward (d = 1) or back (d = -1) in the order of its screen
    function moveInOrder(w, d) {
        if (!tiler.isTiled(w)) return;
        const list = tiler.windowsOn(tiler.outputKey(w));
        const i = tiler.indexIn(list, w);
        if (i < 0 || list.length < 2) return;
        swap(w, list[(i + d + list.length) % list.length]);
    }
    function toggleFloat(w) {
        if (!w) return;
        const on = !tiler.floating[tiler.key(w)];
        if (on) tiler.floatByHand(w); else tiler.setFloating(w, false);
        if (on) {
            // float in the middle at a comfortable size
            const a = tiler.adapter.areaOf(w);
            const cw = Math.round(a.width * 0.6), ch = Math.round(a.height * 0.65);
            w.frameGeometry = Qt.rect(Math.round(a.x + (a.width - cw) / 2),
                    Math.round(a.y + (a.height - ch) / 2), cw, ch);
        }
    }
    function cycleLayout() {
        const all = tiler.choice.allLayouts();
        let i = -1;
        for (let k = 0; k < all.length; k++) if (all[k].id === tiler.cfg.tileLayout) i = k;
        tiler.cfg.tileLayout = all[(i + 1) % all.length].id;
        tiler.save();
        tiler.retile();
        tiler.message(tiler.layoutName(tiler.cfg.tileLayout));
    }
    function changeRatio(d) {
        tiler.cfg.tileRatio = Math.max(15, Math.min(85, tiler.cfg.tileRatio + d));
        tiler.save();
        tiler.retile();
    }
    function changeMasters(d) {
        tiler.cfg.tileMasters = Math.max(1, Math.min(4, tiler.cfg.tileMasters + d));
        tiler.save();
        tiler.retile();
        tiler.message(I.tr("Main windows: %1", tiler.cfg.tileMasters));
    }
}
