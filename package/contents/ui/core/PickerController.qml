import QtQuick
import org.kde.kwin
import "../../code/debug.js" as D
import "../../code/freespace.js" as F
import "../../code/layouts.js" as L
import "../../code/geometry.js" as G

// Window Picker: after a snap the free room shows the other windows as cards.
// A click fills the room, dragging a card into a part of it fills only that
// part (down to an eighth of the screen); the rest is offered next. One window
// left: it fills the last part by itself. The view is view/WindowPicker.qml.
QtObject {
    id: picker
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property Modes modes
    required property Snapper snapper
    required property SnapMemory snaps

    property bool open: false
    property var free: null              // the room the picker shows right now
    property var cards: []               // [{ w, title }] the windows to choose from
    property int selected: 0
    property var anchor: null            // the window that was snapped first
    property var zones: null             // free zones of a snap bar layout (or null)
    readonly property real minArea: anchorArea ? G.area(anchorArea) / 8 : 0
    property var anchorArea: null

    // a window was snapped (layoutZones: the layout's zones, absolute, or null)
    // maximized: only if wanted, and then on the side set for it
    function offer(w, layoutZones, maximized) {
        if (!settings.pickerEnabled || modes.tilingMode || !w) { close(); return; }
        anchor = w; lastPlaced = null; maxMode = false;
        anchorArea = adapter.areaOf(w);
        zones = layoutZones || null;
        if (!maximized) { next(); return; }
        if (!settings.pickerMax) { dismiss(); return; }
        maxMode = true;
        next(half(settings.pickerMaxSide));
    }
    // Maximized: the picker takes one half (0 right, 1 left, 2 bottom); a
    // window chosen there puts the maximized one into the other half.
    property bool maxMode: false
    readonly property var halves: [[{ x: 0.5, y: 0, w: 0.5, h: 1 }, { x: 0, y: 0, w: 0.5, h: 1 }],
        [{ x: 0, y: 0, w: 0.5, h: 1 }, { x: 0.5, y: 0, w: 0.5, h: 1 }],
        [{ x: 0, y: 0.5, w: 1, h: 0.5 }, { x: 0, y: 0, w: 1, h: 0.5 }]]
    function half(side, other) {
        const s = settings, z = halves[Math.max(0, Math.min(2, side))][other ? 1 : 0];
        return L.targetRect(anchorArea, z, s.windowGap, s.edgeMargin);
    }
    // after a snap bar drop: the zones of that layout, as rects on the screen
    function zonesOf(layout, area) {
        const s = settings;
        return layout.zones.map(function (z) {
            return L.targetRect(area, z, s.windowGap, s.edgeMargin); });
    }
    // the next room and its windows; nothing left: close
    function next(room) {
        const list = candidates();
        free = room || nextRoom();
        if (!free || !list.length) { close(); return; }
        cards = list;
        selected = 0;
        open = true;
    }
    // what is placed already: only windows KWin Manager snapped and that still
    // sit there (a window that merely touches an edge leaves its room free).
    // The target counts, not where the window is drawn: on Wayland an app
    // takes a moment to move, and the room must not count as free meanwhile.
    function taken() {
        const a = anchor, out = [placeOf(a) || adapter.rectOf(a.frameGeometry)];
        const list = adapter.stacking();
        for (let i = 0; i < list.length; i++) {
            const o = list[i];
            try {
                if (!o || adapter.sameWin(o, a) || o.minimized || o.deleted) continue;
                if (a.output && o.output && !adapter.sameOutput(a.output, o.output)) continue;
                const r = placeOf(o);
                if (r) out.push(r);
            } catch (e) { D.quiet("picker", "window closing", e); }
        }
        return out;
    }
    // where KWin Manager snapped o, while it is (about) still there; or null
    function placeOf(o) {
        const rec = snaps.get(o);
        if (!rec || !rec.rect) return null;
        const r = adapter.rectOf(o.frameGeometry), t = rec.rect;
        const moving = adapter.sameWin(o, lastPlaced) || adapter.sameWin(o, anchor);
        const there = moving || G.overlapArea(r, t) > G.area(t) / 2;
        return there ? G.rect(t.x, t.y, t.width, t.height) : null;
    }
    property var lastPlaced: null
    function nextRoom() {
        const holes = taken();
        if (zones) {
            const left = zones.filter(function (z) {
                return !holes.some(function (h) {
                    return G.overlapArea(h, z) > G.area(z) / 4; }); });
            left.sort(function (a, b) { return G.area(b) - G.area(a); });
            return left.length ? left[0] : null;
        }
        const room = F.freeRects(anchorArea, holes);
        return room.length ? room[0] : null;
    }
    // windows you could put there: on this screen and desktop, not placed already
    function candidates() {
        const a = anchor, list = adapter.stacking().slice().reverse();
        const placed = taken();
        return list.filter(function (o) {
            try {
                if (!o || o.deleted || adapter.sameWin(o, a) || !o.normalWindow) return false;
                if (o.transient || o.fullScreen || o.resizeable === false || o.skipTaskbar)
                    return false;
                if (adapter.notAppWindow(o) || adapter.isExcluded(o)) return false;
                if (a.output && o.output && !adapter.sameOutput(a.output, o.output)) return false;
                if (!adapter.onCurrentDesktop(o) || !adapter.onCurrentActivity(o)) return false;
                const here = placeOf(o);
                return o.minimized || !here || !placed.some(function (p) {
                    return adapter.sameRect(p, here); });
            } catch (e) { return false; }
        }).map(function (o) {
            return { w: o, title: String(o.caption || o.resourceClass || "") }; });
    }

    // the card i goes to `rect` (part: "all", "first" or "second" of the room)
    function choose(i, rect, part) {
        const c = cards[i];
        if (!c || !free) return;
        const w = c.w, room = free;
        if (maxMode) {                       // the maximized one makes room first
            maxMode = false;
            snapper.snap(anchor, half(settings.pickerMaxSide, true), null);
        }
        place(w, rect || room);
        if (part === "first" || part === "second") {
            const rest = F.rest(room, rect);
            const left = candidates();
            if (left.length === 1 && F.fits(rest, left[0].w.minSize)) { place(left[0].w, rest); }
            else if (left.length) { next(rest); return; }
        }
        next();
    }
    // the window is not activated yet: that would take the keys from the
    // picker and KWin would close it; close() activates the last one
    function place(w, r) {
        try {
            if (w.minimized) w.minimized = false;
            const g = w.frameGeometry;
            snapper.snap(w, r, { w: g.width, h: g.height });
            lastPlaced = w;
        } catch (e) { D.error("picker", "window not placed", e); }
    }
    // the X on a card: the real window closes the normal way (an app may ask
    // to save first); the card goes once KWin says the window is gone
    function closeWindow(i) {
        const c = cards[i];
        try { if (c && c.w.closeable !== false) c.w.closeWindow(); }
        catch (e) { D.error("picker", "window not closed", e); }
    }
    function windowGone(w) {
        if (!open) return;
        if (adapter.sameWin(w, anchor)) { close(); return; }
        cards = cards.filter(function (c) { return !adapter.sameWin(c.w, w); });
        if (!cards.length) close(); else selected = Math.min(selected, cards.length - 1);
    }
    // closed by the user (done, Esc, X): the last placed window comes to the front
    function close() {
        const w = lastPlaced;
        dismiss();
        if (w && !w.deleted) adapter.activate(w);
    }
    // closed because something else happens (a new drag): focus stays where it is
    function dismiss() {
        maxMode = false;
        open = false; free = null; cards = []; zones = null; anchor = null; lastPlaced = null;
    }
    property Connections watch: Connections {
        target: Workspace
        function onWindowRemoved(w) { picker.windowGone(w); }
        function onCurrentDesktopChanged() { picker.dismiss(); }
        function onCurrentActivityChanged() { picker.dismiss(); }
    }
    property Connections modeWatch: Connections {
        target: picker.modes
        function onTilingModeChanged() { picker.dismiss(); }
    }
}
