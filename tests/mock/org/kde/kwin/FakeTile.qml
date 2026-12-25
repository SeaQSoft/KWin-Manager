import QtQuick
// Fake of KWin's custom tile (as far as KWin Manager uses it). Assumed rules:
//  split(dir): parent splits the same way -> a new sibling after this one,
//              both share this tile's space; otherwise this tile becomes a
//              container with two halves (its windows go to the first).
//  resizeByPixels(d, edge): moves one edge; the neighbour sharing it follows.
//  remove(): the tile goes, the neighbour before (or after) takes its space.
QtObject {
    id: t
    property var parentTile: null
    property var tiles: []
    property int layoutDirection: 0          // 0 floating, 1 horizontal, 2 vertical
    property rect absoluteGeometry: Qt.rect(0, 32, 1920, 1048)
    property real padding: 4
    property var windows: []
    property var manager: null
    property int changes: 0                  // bumped on every geometry change

    function make(r) {
        const c = Qt.createComponent("FakeTile.qml");
        return c.createObject(null, { parentTile: t, absoluteGeometry: r, padding: t.padding, manager: t.manager });
    }
    function place() {
        for (let i = 0; i < windows.length; i++) {
            const g = absoluteGeometry, p = padding;
            windows[i].frameGeometry = Qt.rect(g.x + p, g.y + p, g.width - 2 * p, g.height - 2 * p);
        }
        changes++;
    }
    function setGeo(r) {
        const old = absoluteGeometry;
        absoluteGeometry = r;
        layoutKids(old);
        place();
    }
    // children keep their share when this tile changes
    function layoutKids(old) {
        if (!tiles.length || !old || old.width <= 0 || old.height <= 0) return;
        const g = absoluteGeometry;
        for (let i = 0; i < tiles.length; i++) {
            const c = tiles[i].absoluteGeometry;
            if (layoutDirection === 1) {
                const x1 = g.x + Math.round((c.x - old.x) * g.width / old.width);
                const x2 = g.x + Math.round((c.x + c.width - old.x) * g.width / old.width);
                tiles[i].setGeo(Qt.rect(x1, g.y, x2 - x1, g.height));
            } else {
                const y1 = g.y + Math.round((c.y - old.y) * g.height / old.height);
                const y2 = g.y + Math.round((c.y + c.height - old.y) * g.height / old.height);
                tiles[i].setGeo(Qt.rect(g.x, y1, g.width, y2 - y1));
            }
        }
    }
    function split(dir) {
        const g = absoluteGeometry;
        const halves = dir === 1
            ? [Qt.rect(g.x, g.y, Math.round(g.width / 2), g.height), Qt.rect(g.x + Math.round(g.width / 2), g.y, g.width - Math.round(g.width / 2), g.height)]
            : [Qt.rect(g.x, g.y, g.width, Math.round(g.height / 2)), Qt.rect(g.x, g.y + Math.round(g.height / 2), g.width, g.height - Math.round(g.height / 2))];
        if (parentTile && parentTile.layoutDirection === dir) {
            const sib = parentTile.make(halves[1]);
            const list = parentTile.tiles.slice();
            list.splice(list.indexOf(t) + 1, 0, sib);
            parentTile.tiles = list;
            setGeo(halves[0]);
            return;
        }
        layoutDirection = dir;
        const a = make(halves[0]), b = make(halves[1]);
        tiles = [a, b];
        const ws = windows; windows = [];
        for (let i = 0; i < ws.length; i++) ws[i].tile = a;
    }
    function resizeByPixels(d, edge) {
        if (!parentTile) return;
        const sibs = parentTile.tiles, i = sibs.indexOf(t);
        const g = absoluteGeometry;
        if (edge === Qt.RightEdge && i + 1 < sibs.length) {
            const n = sibs[i + 1], ng = n.absoluteGeometry;
            setGeo(Qt.rect(g.x, g.y, g.width + d, g.height));
            n.setGeo(Qt.rect(ng.x + d, ng.y, ng.width - d, ng.height));
        } else if (edge === Qt.BottomEdge && i + 1 < sibs.length) {
            const n = sibs[i + 1], ng = n.absoluteGeometry;
            setGeo(Qt.rect(g.x, g.y, g.width, g.height + d));
            n.setGeo(Qt.rect(ng.x, ng.y + d, ng.width, ng.height - d));
        }
    }
    function remove() {
        if (!parentTile) return;
        const sibs = parentTile.tiles.slice(), i = sibs.indexOf(t);
        const other = sibs[i > 0 ? i - 1 : i + 1];
        sibs.splice(i, 1);
        parentTile.tiles = sibs;
        if (other) {
            const a = other.absoluteGeometry, b = absoluteGeometry;
            const x1 = Math.min(a.x, b.x), y1 = Math.min(a.y, b.y);
            other.setGeo(Qt.rect(x1, y1, Math.max(a.x + a.width, b.x + b.width) - x1, Math.max(a.y + a.height, b.y + b.height) - y1));
        }
        if (sibs.length === 0) parentTile.layoutDirection = 0;
        // like KWin: the windows of a removed tile move on to its neighbour
        const ws = windows; windows = [];
        for (let k = 0; k < ws.length; k++) ws[k].tile = other || null;
    }
    function manage(w) { w.tile = t; }
    function unmanage(w) { if (w.tile === t) w.tile = null; }
}
