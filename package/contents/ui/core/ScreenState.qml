import QtQuick

// The screen in use and its areas. Everything that places windows or draws
// the overlay reads them from here.
//   curOutput  the screen in use (the one under the cursor when it last mattered)
//   scrGeo     its whole geometry, areaGeo the part windows may use (no panels)
//   virtGeo    all screens together
// `adapter` is KWinAdapter.qml.
QtObject {
    id: screen
    required property KWinAdapter adapter

    property var curOutput: null
    property rect scrGeo: Qt.rect(0, 0, 1920, 1080)
    property rect areaGeo: Qt.rect(0, 0, 1920, 1080)
    property rect virtGeo: Qt.rect(0, 0, 1920, 1080)
    // the overlay covers only the screen in use (not all screens at once)
    readonly property rect overlayGeo: scrGeo
    readonly property real aspect: scrGeo.width > 0 ? scrGeo.height / scrGeo.width : 0.5625

    // sent before scrGeo changes to another screen: what is drawn relative to
    // the screen jumps then and must not be animated (see OverlayWindow)
    signal screenChanging()

    function refreshScreen(out) {
        if (!out) return;
        curOutput = out;
        const g = out.geometry;
        if (g.x !== scrGeo.x || g.y !== scrGeo.y || g.width !== scrGeo.width ||
                g.height !== scrGeo.height) screenChanging();
        scrGeo = Qt.rect(g.x, g.y, g.width, g.height);
        const a = adapter.maximizeArea(out);
        areaGeo = Qt.rect(a.x, a.y, a.width, a.height);
    }
    // the screen under the cursor
    function follow() { refreshScreen(adapter.outputAt(adapter.cursor())); }

    function refreshVirtual() {
        const s = adapter.screens();
        if (!s || s.length === 0) return;
        let x1 = Infinity, y1 = Infinity, x2 = -Infinity, y2 = -Infinity;
        for (let i = 0; i < s.length; i++) {
            const g = s[i].geometry;
            x1 = Math.min(x1, g.x); y1 = Math.min(y1, g.y);
            x2 = Math.max(x2, g.x + g.width); y2 = Math.max(y2, g.y + g.height);
        }
        virtGeo = Qt.rect(x1, y1, x2 - x1, y2 - y1);
        // the screen in use was unplugged: go on with the one under the cursor
        if (!s.some(function (o) { return adapter.sameOutput(o, curOutput); })) follow();
    }
}
