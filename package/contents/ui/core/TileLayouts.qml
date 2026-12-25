import QtQuick
import ".."
import "../../code/tiling.js" as T
import "../../code/layouts.js" as L

// Which layout for how many windows, its options and the rects it gives.
// `tiler` is Tiler.qml.
QtObject {
    id: choice
    required property Tiler tiler

    // ------------------------------------------------------------ layouts
    // built-in layouts plus the own layouts of the layout builder; `all` is
    // built again whenever the layouts change (LayoutStore.changed, see App)
    property var all: []
    function refresh() { all = allLayouts(); }
    Component.onCompleted: refresh()
    function allLayouts() {
        const out = T.LAYOUTS.map(function (l) { return { id: l.id, text: l.text, own: false }; });
        const m = tiler.layoutModel;
        for (let i = 0; m && i < m.count; i++) {
            const o = m.get(i);
            if (L.zones(L.parseTree(o.tree)).length >= 2) out.push({ id: "zones:" + o.uid,
                    text: o.name, own: true });
        }
        return out;
    }
    // an own layout by its id ("zones:<uid>"; older settings: "zones:<name>")
    function ownLayout(id) {
        if (!T.isZones(id)) return null;
        const key = String(id).substring(6);
        const m = tiler.layoutModel;
        for (let i = 0; m && i < m.count; i++) if (m.get(i).uid === key) return m.get(i);
        for (let j = 0; m && j < m.count; j++) if (m.get(j).name === key) return m.get(j);
        return null;
    }
    // zones of an own layout; kept per layout until that layout changes
    property var zoneCache: ({})
    function zonesOf(id) {
        if (!T.isZones(id)) return null;
        const o = ownLayout(id);
        if (!o) return null;
        const c = zoneCache[id];
        if (c && c.tree === o.tree) return c.zones;
        const z = sortedZones(o);
        zoneCache[id] = { tree: o.tree, zones: z };
        return z;
    }
    function sortedZones(o) {
        if (o) {
            // the biggest zone is the main place, like in the built-in
            // layouts; equal ones go left to right, top to bottom
            return L.zones(L.parseTree(o.tree)).slice().sort(function (a, b) {
                const d = b.w * b.h - a.w * a.h;
                if (Math.abs(d) > 0.0001) return d;
                return Math.abs(a.x - b.x) > 0.0001 ? a.x - b.x : a.y - b.y;
            });
        }
        return null;
    }
    // the rules by window count, read again only when the setting changes
    readonly property var parsedRules: {
        try { return JSON.parse(tiler.cfg ? tiler.cfg.tileRules || "[]" : "[]"); }
        catch (e) { return []; }
    }
    function rules() { return tiler.cfg.tileRulesOn ? parsedRules : []; }
    // the layout for n windows (layout by window count, if switched on)
    function layoutFor(n) {
        const id = T.layoutFor(n, tiler.cfg.tileLayout, rules());
        if (T.isZones(id) && !zonesOf(id)) return "tile";     // own layout was deleted
        return id;
    }
    function options(kind) {
        return { margin: tiler.cfg.edgeMargin, gap: tiler.cfg.windowGap,
                ratio: tiler.cfg.tileRatio / 100, masters: tiler.cfg.tileMasters,
                 flip: tiler.cfg.tileFlip, single: tiler.cfg.tileSingleWidth / 100,
                         singleNoGap: tiler.cfg.tileSingleNoGap,
                 zones: zonesOf(kind) };
    }
    function rectsFor(kind, n, area) { return T.arrange(kind, n, area, options(kind)); }
}
