import QtQuick
import QtQml.Models
import "../code/debug.js" as D
import "../code/tiling.js" as T
import "../code/constants.js" as C
import "core"
import "../code/i18n.js" as I

// Automatic tiling. Keeps an order of windows per screen and gives every
// window its place from the chosen layout. Windows can float (taken out),
// be swapped or promoted to the main place. Moves are animated.
Item {
    id: tiler
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property SnapMemory snaps
    required property Modes modes
    required property DragContext dragInfo
    required property ListModel layoutModel   // the own layouts (layout builder)
    required property GlideLink motion        // Glide on: the compositor animates
    // something worth a short note on screen (layout changed, ...)
    signal message(string text)
    // the user took a window out of the tiling by hand (may be remembered for its app)
    signal floatedByHand(var w)

    readonly property var cfg: settings
    readonly property bool active: modes.tilingMode

    property var order: []           // internal ids, first = main window
    property var floating: ({})      // id -> true: the user took it out
    property var placed: ({})        // id -> rect we gave it last time
    property var gone: ({})          // id -> time it closed: never adopt again
                                     // (forgotten a while later, see forgetGone)
    property string lastActive: ""   // last tiled window that had the focus
    property bool applying: false

    function key(w) { return String(w.internalId); }

    // "Always floating" as a set, worked out again only when the setting changes
    // "Always floating" apps (a set) and taking windows out by hand
    TileFloating { id: floatingPart; tiler: tiler }
    readonly property var floatSet: floatingPart.floatSet
    function floatByHand(w) { floatingPart.floatByHand(w); }
    function alwaysFloat(cls) { floatingPart.alwaysFloat(cls); }

    // windows that take part: normal, resizable, on this desktop, not
    // minimized/fullscreen/closing, not excluded and not floated by the user
    function tileable(w) {
        if (!w) return false;
        try {
            if (w.deleted || gone[key(w)]) return false;
            if (!w.normalWindow || w.transient || w.minimized || w.fullScreen) return false;
            if (w.maximizeMode === 3) return false;     // maximized: a pause, keeps its place
            if (w.resizeable === false) return false;
            if (w.skipTaskbar) return false;
            if (adapter.notAppWindow(w)) return false;
            if (floatSet[String(w.resourceClass || "").toLowerCase()] ||
                    floatSet[String(w.resourceName || "").toLowerCase()]) return false;
        } catch (e) { return false; }
        if (floating[key(w)]) return false;
        if (adapter.isExcluded(w)) return false;
        return adapter.onCurrentDesktop(w) && adapter.onCurrentActivity(w);
    }

    // place of every id in `order`, worked out again only when the order changes
    readonly property var orderIndex: {
        const m = {};
        for (let i = 0; i < order.length; i++) m[order[i]] = i;
        return m;
    }
    // place of w in a list of windows (compared by id, never by object)
    function indexIn(list, w) {
        const id = key(w);
        for (let i = 0; i < list.length; i++) if (list[i] && key(list[i]) === id) return i;
        return -1;
    }
    function indexOf(w) { const i = orderIndex[key(w)]; return i === undefined ? -1 : i; }
    function isTiled(w) { return active && orderIndex[key(w)] !== undefined && tileable(w); }

    // where a new window joins: 0 at the end, 1 main place, 2 after the active one
    function insertMode() { return cfg.tileInsert; }

    function track(w) {
        if (!w) return;
        const id = key(w);
        if (order.indexOf(id) >= 0) return;
        const o = order.slice();
        const mode = insertMode();
        const at = o.indexOf(lastActive);
        if (mode === 1) o.unshift(id);
        else if (mode === 2 && at >= 0) o.splice(at + 1, 0, id);
        else o.push(id);
        order = o;
    }
    function untrack(w) {
        const id = key(w);
        kwin.release(w);
        order = order.filter(function (x) { return x !== id; });
        const f = Object.assign({}, floating); delete f[id]; floating = f;
        delete placed[id];
        delete animator.anims[id];
        gone[id] = Date.now();
        forgetGone();                // also in mode 1, where retile never runs
        if (lastActive === id) lastActive = "";
    }

    // a closed window lingers only for its close animation; after that its id
    // never comes back, so it does not have to be kept
    function forgetGone() {
        const now = Date.now();
        for (const id in gone) if (now - gone[id] > C.TILE_FORGET_GONE_MS) delete gone[id];
    }
    function revive(w) { if (w) delete gone[key(w)]; }
    function schedule() { if (active) retileTimer.restart(); }
    property bool waiting: false     // a retile came in during a drag
    // the drag or resize is over: catch up on a retile that had to wait
    Connections {
        target: tiler.dragInfo
        function onDragWinChanged() { tiler.catchUp(); }
        function onResizeWinChanged() { tiler.catchUp(); }
    }
    function catchUp() { if (waiting && !dragInfo.dragWin && !dragInfo.resizeWin) schedule(); }

    // ------------------------------------------------ for the Tile* parts
    function setOrder(o) { order = o; }
    function setFloatingMap(f) { floating = f; }
    function beginApply() { applying = true; }
    function endApply() { applying = false; }
    function save() { settings.save(); }
    // the name of a layout as shown to the user (built-in or own)
    function layoutName(id) {
        if (!T.isZones(id)) return I.tr(T.LAYOUTS[T.layoutIndex(id)].text);
        const o = choice.ownLayout(id);
        return I.layoutName(o ? o.name : String(id).substring(6));
    }
    Timer { id: retileTimer; interval: C.RETILE_SOON_MS; onTriggered: tiler.retile() }

    // every live window by id (closed windows linger in the stacking order
    // during their close animation – they must not keep their place)
    function byId() {
        const map = {};
        const list = adapter.windows();
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            try {
                if (w && !w.deleted) map[key(w)] = w;
            } catch (e) { D.quiet("Tiler", "window closing", e); }
        }
        return map;
    }
    function outputKey(w) { try {
        return w.output ? String(w.output.name) : "";
    } catch (e) { return ""; } }

    // windows of one screen in order: [w]
    function windowsOn(outKey, map) {
        map = map || byId();
        const out = [];
        for (let i = 0; i < order.length; i++) {
            const w = map[order[i]];
            if (w && tileable(w) && outputKey(w) === outKey) out.push(w);
        }
        return out;
    }

    TileLayouts { id: choicePart; tiler: tiler }
    property alias choice: choicePart
    readonly property var layoutChoices: choicePart.all     // for the editor
    function refreshLayouts() { choice.refresh(); }
    function zonesOf(id) { return choice.zonesOf(id); }

    function areaFor(w) { return adapter.areaOf(w); }

    // pick up windows that appeared while tiling was off
    function adoptAll() {
        const map = byId();
        for (const id in map) if (tileable(map[id])) track(map[id]);
    }

    // animate: this arrangement glides (true) or jumps (false) whatever the
    // tiling animation says - a swap follows "Animate windows" too
    function retile(animate) {
        if (!active) return;
        // never pull at a window the user is dragging or resizing
        // (waits until the drag or resize is over - see onPhaseChanged below)
        if (dragInfo.dragWin || dragInfo.resizeWin) { waiting = true; return; }
        waiting = false;
        adoptAll();
        const done = {};
        const map = byId();
        // drop ids of windows that are gone
        order = order.filter(function (id) { return !!map[id]; });
        forgetGone();
        applying = true;
        // `applying` must never stay on: a window closing half way would else
        // stop every later retile from its own state changes (WindowHooks)
        try {
            const laid = {};
            for (let i = 0; i < order.length; i++) {
                const w = map[order[i]];
                if (!w || !tileable(w)) continue;
                const ok = outputKey(w);
                if (done[ok]) continue;
                done[ok] = true;
                layoutScreen(w, windowsOn(ok, map), laid, animate);
            }
            laidOut = laid;
        } finally {
            applying = false;
        }
    }

    // the windows of one screen (w: one of them) into their places
    function layoutScreen(w, list, laid, animate) {
        const mark = function (x) { laid[key(x)] = true; };
        if (useKwinTiles && kwin.layOut(w, list)) { list.forEach(mark); return; }
        const kind = choice.layoutFor(list.length);
        const rects = choice.rectsFor(kind, list.length, areaFor(w));
        for (let j = 0; j < list.length; j++) {
            place(list[j], rects[j], animate);
            mark(list[j]);
        }
        // "one at a time": the active window stays in front
        if (kind !== "monocle") return;
        const aw = adapter.activeWindow();
        try {
            if (aw && list.some(function (o) { return adapter.sameWin(o, aw); })) adapter.raise(aw);
        } catch (e) { D.quiet("Tiler", "window closing", e); }
    }

    // ---------------------------------------------------- KWin's own tiles
    // (setting "Use KWin's tiles"): KWin moves the neighbours itself. The gap
    // is KWin's padding, so it is the same at the screen edges.
    readonly property bool useKwinTiles: active && !!cfg && cfg.tileKwinTiles
    KwinTiles { id: kwinPart; tiler: tiler }
    property alias kwin: kwinPart
    // w now belongs to the tiling at rect r: not a snap any more
    function notePlaced(w, r) {
        placed[key(w)] = { x: r.x, y: r.y, width: r.width, height: r.height };
        snaps.removeId(key(w));
    }
    onUseKwinTilesChanged: { if (!useKwinTiles) kwin.stop(); schedule(); }
    Component.onDestruction: kwin.stop()

    function place(w, r, animate) {
        if (!r) return;
        const rc = adapter.wholeRect(r);
        kwin.release(w);
        adapter.freeWindow(w);
        const id = key(w);
        // only windows that were in the last layout glide; one that just came
        // back (restored from the taskbar, new, other desktop) is set at once –
        // KWin's restore animation is still running and must not be disturbed
        const known = !!laidOut[id];
        notePlaced(w, rc);
        const now = animator.anims[id] ? animator.anims[id].to : w.frameGeometry;
        if (adapter.sameRect(now, rc)) return;
        // a new window appears right in its place; the others glide
        const held = adapter.sameWin(dragInfo.dragWin, w) ||
                adapter.sameWin(dragInfo.resizeWin, w);
        const glide = animate === undefined ? cfg.tileAnimate : animate;
        if (known && glide && cfg.tileAnimMs > 0 && !held && !motion.active)
            animator.animate(w, rc);
        else { delete animator.anims[id]; w.frameGeometry = rc; }
    }

    TileAnimator { id: animatorPart; tiler: tiler }
    property alias animator: animatorPart
    property var laidOut: ({})       // ids placed by the last retile

    TileActions { id: actionsPart; tiler: tiler }
    property alias actions: actionsPart

    function setFloating(w, on) {
        const f = Object.assign({}, floating);
        if (on) { f[key(w)] = true; kwin.release(w); } else { delete f[key(w)]; track(w); }
        floating = f;
        delete animator.anims[key(w)];
        schedule();
    }

    TileResize { id: resizerPart; tiler: tiler }
    property alias resizer: resizerPart
    function resized(w, r) { if (!kwin.owned[key(w)]) resizer.resized(w, r); }
    function liveResize(w, r) { if (!kwin.owned[key(w)]) resizer.liveResize(w, r); }

    onActiveChanged: if (active) { adoptAll(); retile(); } else { animator.finishAnims();
            placed = ({}); laidOut = ({}); }
    Component.onCompleted: if (active) schedule()

    // what makes the windows be arranged anew (settings, desktop, screens)
    TileWatch { tiler: tiler }
    function noteActive(w) {
        try {
            if (w && order.indexOf(key(w)) >= 0) lastActive = key(w);
        } catch (e) { D.quiet("Tiler", "window closing", e); }
    }
}
