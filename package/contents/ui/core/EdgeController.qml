import QtQuick
import "../../code/constants.js" as C
import "../../code/debug.js" as D
import "../../code/geometry.js" as G
import "../../code/layouts.js" as L
import "../../code/edges.js" as E

// Screen edges: which edge or corner the cursor is at, what it would do, the fill timer.
Item {
    visible: false
    id: edges
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property ScreenState screen
    required property Modes modes
    required property DragContext dragInfo
    required property PreviewState preview
    required property Snapper snapper
    function stopTimers() { edgeTimer.stop(); fillTimer.stop(); }

    // screen edges and window magnet
    property string edgePending: ""          // edge under the cursor, waiting for edgeDelay
    property string edgeActive: ""           // edge that will be used on drop
    property int edgeStage: 1                // 2 = held long enough to fill the free space
    property var fillOthers: []              // rects of the other windows (hold to fill)
    property var dragBlockers: []            // rects of tiled windows (smart fill)
    // an edge in reach: the snap bar keeps its handle, swapping waits
    readonly property bool busy: edgePending !== "" || edgeActive !== ""
    // edges where another screen continues: the cursor passes over there
    function blockedEdges(p) {
        const b = { left: false, right: false, top: false, bottom: false };
        const s = adapter.screens(), c = screen.scrGeo;
        for (let i = 0; i < s.length; i++) {
            const g = s[i].geometry;
            const same = g.x === c.x && g.y === c.y && g.width === c.width &&
                    g.height === c.height;
            if (same) continue;
            const inY = p.y >= g.y && p.y < g.y + g.height;
            const inX = p.x >= g.x && p.x < g.x + g.width;
            const t = C.SCREEN_TOUCH_PX;
            if (inY && Math.abs(g.x + g.width - c.x) <= t) b.left = true;
            if (inY && Math.abs(g.x - (c.x + c.width)) <= t) b.right = true;
            if (inX && Math.abs(g.y + g.height - c.y) <= t) b.top = true;
            if (inX && Math.abs(g.y - (c.y + c.height)) <= t) b.bottom = true;
        }
        return b;
    }
    function currentEdge(p) {
        return E.edgeAt(p, adapter.rectOf(screen.scrGeo), {
            distance: settings.edgeDistance, cornerPercent: settings.edgeCornerSize,
            // every edge and corner is always on; the top edge maximizes
            top: true, sides: true, bottom: true, corners: true
        }, blockedEdges(p));
    }
    // What dropping on an edge does: { kind: "max" | "rect", rect }
    function edgePlan(edge) {
        if (!edge) return null;
        let name = edge;
        if (edge === "top") name = "max";
        const area = adapter.rectOf(screen.areaGeo);
        let r = name === "max" ? area :
                L.targetRect(area, E.zoneFor(name), settings.windowGap,
                settings.edgeMargin);
        r = G.rect(r.x, r.y, r.width, r.height);
        let kind = name === "max" ? "max" : "rect";
        if (settings.edgeSmart && dragBlockers.length > 0) {
            const fitted = E.fitFree(r, edge, dragBlockers, area);
            if (!adapter.sameRect(fitted, r)) { r = fitted; kind = "rect"; }
        }
        if (edgeStage === 2 && settings.edgeFill && kind === "rect") {
            const m = settings.edgeMargin;
            const bounds = G.rect(area.x + m, area.y + m, area.width - 2 * m, area.height - 2 * m);
            r = E.fillFree(edge, r, fillOthers, bounds, settings.windowGap);
        }
        return { kind: kind, rect: r };
    }
    function setEdge(edge) {
        if (edge === edgePending) return;
        edgePending = edge;
        edgeTimer.stop();
        fillTimer.stop();
        edgeStage = 1;
        if (!edge) { edgeActive = ""; showPreview(); return; }
        if (settings.edgeDelay <= 0) { edgeActive = edge; showPreview(); startFillTimer(); }
        else { edgeActive = ""; showPreview(); edgeTimer.restart(); }
    }
    // the active edge is the preview's (shown only if the user wants it)
    function showPreview() {
        if (!edgeActive) { preview.drop("edge"); return; }
        const plan = settings.edgePreview ? edgePlan(edgeActive) : null;
        preview.want("edge", plan ? plan.rect : null);
    }
    function applyPlan(w, plan) {
        if (plan.kind === "max") {
            try { w.setMaximize(true, true); } catch (e) { D.error("edges", "not maximized", e); }
        } else {
            snapper.snap(w, plan.rect, dragInfo.dragStartSize);
        }
    }
    Timer {
        id: edgeTimer
        interval: Math.max(0, settings.edgeDelay)
        onTriggered: if (dragInfo.dragWin && edges.edgePending) {
            edges.edgeActive = edges.edgePending; edges.showPreview(); edges.startFillTimer();
        }
    }
    // second stage: still at the edge after edgeFillDelay
    Timer {
        id: fillTimer
        interval: Math.max(100, settings.edgeFillDelay)
        onTriggered: if (dragInfo.dragWin && edges.edgeActive &&
                edges.edgeActive === edges.edgePending) {
            edges.edgeStage = 2; edges.showPreview();
        }
    }
    function startFillTimer() { if (settings.edgeFill) fillTimer.restart(); }
    // ------------------------------------------------------------ for DragMachine
    // the windows to fit around belong to the screen the cursor is on now
    property var dragW: null
    Connections {
        target: edges.screen
        // areaGeo is set last when the screen changes
        function onAreaGeoChanged() { if (edges.dragW) edges.followScreen(edges.dragW); }
    }
    function followScreen(w) {
        const cfg = settings;
        dragBlockers = modes.edgeOn && cfg.edgeSmart ?
                adapter.dockedRects(w, screen.areaGeo, screen.curOutput) : [];
        fillOthers = modes.edgeOn && cfg.edgeFill ? adapter.otherRects(w) : [];
    }
    function beginDrag(w) {
        dragW = w;
        followScreen(w);
        edgeStage = 1; edgePending = ""; edgeActive = "";
        preview.drop("edge");
    }
    function endDrag() {
        dragW = null;
        stopTimers();
        edgeStage = 1; edgePending = ""; edgeActive = "";
        preview.drop("edge");
    }
}
