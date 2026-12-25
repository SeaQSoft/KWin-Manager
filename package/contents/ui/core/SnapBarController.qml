import QtQuick
import QtQml.Models
import "../../code/layouts.js" as L
import "../../code/i18n.js" as I
import "../../code/barmetrics.js" as M

// The snap bar: whether it is hidden, a handle or open, the zone under the
// cursor, snapping a window into a zone. It only holds state - the overlay
// (view/OverlayWindow.qml) draws and animates it.
Item {
    visible: false
    id: bar
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property ScreenState screen
    required property DragContext dragInfo
    required property ListModel layoutModel
    required property PreviewState preview
    required property Snapper snapper
    // ------------------------------------------------------------ what it shows
    property var barLayouts: []              // the layouts on the bar (built by rebuildBar)
    property bool demoMode: false            // the bar plays itself (settings preview)
    // the drag has to be looked at again (the bar may show its handle)
    signal updateWanted()
    // the overlay window opens / closes (view/OverlayWindow.qml follows)
    signal overlayOpening()
    signal overlayClosing()
    // the bar's size, the same numbers the view uses
    readonly property var metrics: M.metrics({ scale: settings.barScale / 100,
            thumbW: settings.thumbWidth, aspect: screen.aspect, perRow: settings.perRow,
            showName: settings.showLayoutName, count: barLayouts.length })

    // One in-curve and a matching out-curve per style, so sliding back up
    // feels like the reverse of sliding down.
    readonly property var easingIn:  [Easing.OutCubic, Easing.OutQuart, Easing.OutBack,
            Easing.OutExpo, Easing.InOutQuad, Easing.Linear]
    readonly property var easingOut: [Easing.InCubic,  Easing.InQuart,  Easing.InBack,
            Easing.InExpo,  Easing.InOutQuad, Easing.Linear]
    readonly property int easingStyleIdx: Math.max(0, Math.min(5, settings.easingStyle))
    readonly property int easingType: easingIn[easingStyleIdx]
    readonly property int easingOutType: easingOut[easingStyleIdx]

    function stopDemo() { demoStep.stop(); demoMode = false; }
    function stopTimers() { showTimer.stop(); hideTimer.stop(); }
    function closeSoon() { closeTimer.restart(); }

    function rebuildBar() {
        const out = [];
        for (let i = 0; i < layoutModel.count; i++) {
            const o = layoutModel.get(i);
            if (o.shown) out.push({ name: I.layoutName(o.name),
                    zones: L.zones(L.parseTree(o.tree)) });
        }
        barLayouts = out;
    }
    // ------------------------------------------------------------------- state
    property int barState: 0                 // 0 hidden, 1 handle, 2 open
    property bool barExpanded: false         // stays true while an open bar slides away
    readonly property bool barShown: barState > 0
    readonly property bool zoneHovered: barState === 2 && hoverZone >= 0
    property int hoverLayout: -1
    property int hoverZone: -1
    // The bar slides in (its handle with the two-stage bar). While it slides it
    // is not yet where barmetrics expects it: the overlay tells how far above
    // its place it is drawn right now, so a zone counts where you see it.
    property bool sliding: false
    property real drawnShift: 0
    onBarShownChanged: {
        sliding = barShown && settings.slideInDuration > 0;
        if (sliding) slideTimer.restart(); else slideTimer.stop();
    }
    function snapWindow(w, z, area) {
        const r = L.targetRect(area, z, settings.windowGap, settings.edgeMargin);
        snapper.snap(w, r, dragInfo.dragStartSize);
    }
    function updateBar(p, edge) {
        const relY = p.y - screen.areaGeo.y;
        const relX = p.x - screen.scrGeo.x;
        const half = screen.scrGeo.width * settings.activationWidth / 200;
        // a corner belongs to the screen edges, the bar stays out of it
        const inX = Math.abs(relX - screen.scrGeo.width / 2) <= half && edge.length !== 2;
        if (barState === 2) { followOpenBar(p); return; }
        // hovering the handle opens the bar even a bit below the trigger distance
        const wantOpen = inX && (relY <= settings.triggerDistance || overHandle(p));
        const wantPeek = settings.twoStage && inX && relY <= settings.peekDistance;
        if (wantOpen) {
            if (barState === 0 && settings.twoStage) barState = 1;
            if (!showTimer.running) showTimer.restart();
        } else {
            showTimer.stop();
            barState = wantPeek ? 1 : 0;
        }
    }

    // the bar is open: keep it while the cursor is near, find the zone under it
    function followOpenBar(p) {
        const mt = metrics, m = settings.hideMargin;
        const bx = screen.scrGeo.x + (screen.scrGeo.width - mt.fullW) / 2;
        const by = screen.areaGeo.y + settings.slideDistance;
        const inside = p.x >= bx - m && p.x <= bx + mt.fullW + m && p.y <= by + mt.fullH + m;
        if (inside) hideTimer.stop();
        else if (!hideTimer.running) hideTimer.restart();
        if (!barExpanded) {
            setHover(-1, -1);
            return;
        }
        const h = M.hit(mt, barLayouts, p.x - bx, p.y - by - (sliding ? drawnShift : 0));
        setHover(h.layout, h.zone);
    }

    // is the cursor over the handle (the small pill of stage 1)?
    function overHandle(p) {
        if (barState !== 1) return false;
        const mt = metrics;
        const px = screen.scrGeo.x + (screen.scrGeo.width - mt.pillW) / 2;
        const py = screen.areaGeo.y + settings.slideDistance;
        return p.x >= px - 24 && p.x <= px + mt.pillW + 24 && p.y <= py + mt.pillH + 24;
    }
    function setHover(li, zi) {
        if (li === hoverLayout && zi === hoverZone) return;
        hoverLayout = li;
        hoverZone = zi;
        updatePreview();
    }
    // a hovered zone is the bar's preview (and keeps the edges' and swapping's away)
    function updatePreview() {
        const li = hoverLayout, zi = hoverZone;
        if (zi < 0 || li < 0 || li >= barLayouts.length) { preview.drop("bar"); return; }
        preview.want("bar", settings.showPreview ? L.targetRect(screen.areaGeo,
                barLayouts[li].zones[zi], settings.windowGap, settings.edgeMargin) : null);
    }
    onBarStateChanged: {
        if (barState === 2) barExpanded = true;
        else if (barState === 1) barExpanded = false;
    }
    function overlayShow() {
        screen.refreshVirtual();
        closeTimer.stop();
        overlayOpening();
    }
    // Plays the bar on the current screen so settings can be tried out.
    function demoBar() {
        if (dragInfo.dragWin) return;
        demoMode = true;
        screen.refreshScreen(adapter.outputAt(adapter.cursor()));
        overlayShow();
        barState = 0;
        demoStep.step = 0;
        demoStep.interval = 60;
        demoStep.restart();
    }
    // ------------------------------------------------------------------ timers
    Timer {
        id: showTimer
        interval: Math.max(0, settings.showDelay)
        onTriggered: if (dragInfo.dragWin || demoMode) bar.barState = 2
    }
    // the slide is over: the cursor may already rest on a zone
    Timer {
        id: slideTimer
        interval: Math.max(0, settings.slideInDuration)
        onTriggered: {
            bar.sliding = false;
            if (bar.barState === 2 && dragInfo.dragWin)        // (the demo hovers by itself)
                bar.followOpenBar(adapter.cursor());
        }
    }
    Timer {
        id: hideTimer
        interval: Math.max(0, settings.hideDelay)
        onTriggered: {
            bar.setHover(-1, -1);
            bar.barState = 0;
            updateWanted();       // may bring the handle back if still near the top
        }
    }
    Timer {
        id: closeTimer
        interval: Math.max(settings.slideOutDuration, 0) + 80
        onTriggered: if (!dragInfo.dragWin && !demoMode) {
            bar.overlayClosing();
            bar.barExpanded = false;
        }
    }
    // demo: handle -> open bar -> walk over a few layouts -> slide away
    Timer {
        id: demoStep
        property int step: 0
        interval: 60
        repeat: true
        onTriggered: {
            step++;
            if (step === 1) {
                bar.barState = settings.twoStage ? 1 : 2;
                interval = settings.twoStage ? 500 :
                        Math.max(settings.slideInDuration, 200);
            } else if (step === 2) {
                bar.barState = 2;
                interval = Math.max(settings.slideInDuration, 200) + 250;
            } else if (step >= 3 && step < 3 + Math.min(4, barLayouts.length)) {
                bar.setHover(step - 3, 0);
                interval = 380;
            } else {
                bar.setHover(-1, -1);
                bar.barState = 0;
                demoMode = false;
                stop();
                closeTimer.restart();
            }
        }
    }
    // no bar zone under the cursor, bar back to hidden
    function resetHover() { setHover(-1, -1); barState = 0; }
}
