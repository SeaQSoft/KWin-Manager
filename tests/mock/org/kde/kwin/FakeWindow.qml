import QtQuick
QtObject {
    id: fw
    property bool deleted: false
    property bool managed: true
    property bool normalWindow: true
    property bool resizeable: true
    property bool fullScreen: false
    property bool move: false
    property bool resize: false
    property bool minimized: false
    property bool maximizable: true
    property bool onAllDesktops: true
    property var desktops: []
    property var output: null
    property var tile: null
    property var lastTile: null
    // like a real KWin now and then: taken out of a tile, the window is put
    // back into it a moment later (holdTile times)
    property int holdTile: 0
    property var backTo: null
    onTileChanged: {
        if (!tile && lastTile && holdTile > 0) {
            holdTile--; backTo = lastTile;
            Qt.callLater(function () { if (fw.backTo) { fw.tile = fw.backTo; fw.backTo = null; } });
        }
        if (lastTile) { const l = lastTile.windows.slice(); const i = l.indexOf(fw); if (i >= 0) { l.splice(i, 1); lastTile.windows = l; } }
        lastTile = tile;
        if (tile) { tile.windows = tile.windows.concat([fw]); tile.place(); }
    }
    property string internalId: "{test-1}"
    property string resourceClass: "kate"
    property string caption: resourceClass + " window"
    property bool skipTaskbar: false
    property bool popupWindow: false
    property bool hidden: false
    property var activities: []
    property bool closeable: true
    property bool minimizable: true
    property var icon: null
    property bool closed: false
    function closeWindow() { closed = true; }
    property rect frameGeometry: Qt.rect(400, 300, 800, 500)
    property bool maximized: false
    // 0 restored, 1 vertically, 2 horizontally, 3 full (KWin's MaximizeMode)
    readonly property int maximizeMode: maximized ? 3 : 0
    property real opacity: 1
    property size minSize: Qt.size(0, 0)
    property size maxSize: Qt.size(0, 0)
    signal interactiveMoveResizeStarted()
    // like KWin: the step carries the new geometry (frameGeometry may follow later)
    signal interactiveMoveResizeStepped(rect geometry)
    signal interactiveMoveResizeFinished()
    function setMaximize(a, b) { maximized = a && b; if (maximized) frameGeometry = Qt.rect(0, 32, 1920, 1048); }
}
