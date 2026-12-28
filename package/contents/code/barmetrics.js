.pragma library
// The snap bar's size and where its thumbnails sit. One place for the bar
// itself (SnapBar.qml) and for finding the zone under the cursor
// (SnapBarController.qml), so the controller never has to ask the view.

// the thumbnails are a little taller than the screen: easier to hit
var TALLER = 1.15;

// o: { scale, thumbW, aspect, perRow, showName, count }
function metrics(o) {
    const s = o.scale;
    const pad = Math.round(12 * s), gap = Math.round(12 * s);
    const tw = Math.max(24, Math.round(o.thumbW * s));
    const th = Math.max(14, Math.round(tw * o.aspect * TALLER));
    const cols = Math.max(1, o.perRow > 0 ? Math.min(o.perRow, o.count) : o.count);
    const rows = Math.max(1, Math.ceil(o.count / cols));
    const nameH = o.showName ? Math.round(24 * s) : 0;
    const fullW = pad * 2 + cols * tw + (cols - 1) * gap;
    const fullH = pad * 2 + rows * th + (rows - 1) * gap + nameH;
    return { pad: pad, gap: gap, tw: tw, th: th, cols: cols, rows: rows, nameH: nameH,
             fullW: fullW, fullH: fullH,
             pillW: Math.round(Math.min(fullW, 132 * s)), pillH: Math.round(16 * s) };
}

// Which layout/zone lies under (x, y)? Measured from the open bar's top-left
// corner; the thumbnails sit in a grid, row by row.
function hit(m, layouts, x, y) {
    const none = { layout: -1, zone: -1 };
    const col = Math.floor((x - m.pad) / (m.tw + m.gap));
    const row = Math.floor((y - m.pad) / (m.th + m.gap));
    if (col < 0 || row < 0 || col >= m.cols) return none;
    const i = row * m.cols + col;
    if (i >= layouts.length) return none;
    const tx = x - m.pad - col * (m.tw + m.gap), ty = y - m.pad - row * (m.th + m.gap);
    if (tx >= m.tw || ty >= m.th) return none;              // between two thumbnails
    const zx = tx / m.tw, zy = ty / m.th, zs = layouts[i].zones;
    for (let j = 0; j < zs.length; j++) {
        const z = zs[j];
        if (zx >= z.x && zx < z.x + z.w && zy >= z.y && zy < z.y + z.h)
            return { layout: i, zone: j };
    }
    return none;
}
