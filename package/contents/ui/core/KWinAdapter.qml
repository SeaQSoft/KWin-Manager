import QtQuick
import "../../code/constants.js" as C
import "../../code/debug.js" as D
import "../../code/geometry.js" as G
import org.kde.kwin

// The one place that asks KWin about windows and screens: filters (no tool tips,
// hidden or own windows), window under the cursor, usable screen area.
QtObject {
    id: adapter
    required property SnapMemory snaps
    property string editorTitle: ""       // the settings editor's title (never moved)

    function outputAt(p) {
        const s = Workspace.screens;
        for (let i = 0; i < s.length; i++) {
            const g = s[i].geometry;
            if (p.x >= g.x && p.x < g.x + g.width && p.y >= g.y && p.y < g.y +
                    g.height) return s[i];
        }
        return Workspace.activeScreen;
    }
    function sameRect(a, b) {
        const t = C.SAME_RECT_PX;
        return Math.abs(a.x - b.x) <= t && Math.abs(a.y - b.y) <= t
            && Math.abs(a.width - b.width) <= t && Math.abs(a.height - b.height) <= t;
    }
    // The script's own windows (settings editor, OSD) are
    // KWin-internal windows and must never be snapped, tiled or swapped.
    // Tool tips (e.g. "Close" over the title bar buttons), menus, pop-ups
    // and other short-lived helper windows are no app windows. KWin may
    // report them as "normal", so look at every hint it gives.
    function notAppWindow(w) {
        try {
            if (w.popupWindow || w.tooltip || w.notification || w.criticalNotification ||
                    w.onScreenDisplay
                || w.appletPopup || w.splash || w.utility || w.menu || w.dropdownMenu || w.popupMenu
                || w.comboBox || w.dndIcon || w.outline || w.specialWindow || w.desktopWindow ||
                        w.dock) return true;
            if (w.closeable === false && w.minimizable === false) return true;
        } catch (e) { return true; }        // not readable: not an app window
        return false;
    }
    function isExcluded(w) {
        if (notAppWindow(w)) return true;
        // our own windows (overlay, editor, OSD) are never
        // moved, tiled or magnetized – KWin may report them as normal windows
        try {
            // KWin's own windows are not "managed" clients – the surest sign
            if (w.managed === false) return true;
            if (String(w.resourceClass || "").toLowerCase().indexOf("kwin") === 0) return true;
            // exact titles only – an app window may well be called "KWin Manager – Dolphin"
            const c = String(w.caption || "");
            return c === editorTitle || C.OWN_TITLES.indexOf(c) >= 0;
        } catch (e) {
            // not sure what it is: leave it alone rather than move it
            D.error("adapter", "window not readable, left alone", e);
            return true;
        }
    }
    function isEligible(w) {
        if (!w || !w.normalWindow || !w.resizeable || w.fullScreen) return false;
        return !isExcluded(w);
    }
    // ------------------------------------------------- window registry
    // Every question to KWin's Workspace goes through here (the signals are
    // followed in WindowHooks.qml). One place to adapt when KWin changes.
    function cursor() { const c = Workspace.cursorPos; return { x: c.x, y: c.y }; }
    function activeWindow() { return Workspace.activeWindow; }
    function activate(w) {
        try { Workspace.activeWindow = w; }
        catch (e) { D.quiet("KWinAdapter", "window closing", e); }
    }
    function activeScreen() { return Workspace.activeScreen; }
    function stacking() { return Workspace.stackingOrder || []; }
    // all windows (windowList where KWin has it, the stacking order otherwise)
    function windows() {
        try { return Workspace.windowList(); } catch (e) { return stacking(); }
    }
    function screens() { return Workspace.screens || []; }
    function raise(w) {
        try { Workspace.raiseWindow(w); } catch (e) { D.quiet("KWinAdapter", "window closing", e); }
    }
    function maximizeArea(out) {
        return Workspace.clientArea(KWin.MaximizeArea, out, desktopOn(out));
    }
    // Since Plasma 6.7 every screen can show its own desktop
    function desktopOn(out) {
        if (out && typeof Workspace.currentDesktopForScreen === "function") {
            try {
                const d = Workspace.currentDesktopForScreen(out);
                if (d) return d;
            } catch (e) { D.quiet("KWinAdapter", "no desktop for this screen", e); }
        }
        return Workspace.currentDesktop;
    }
    // KWin's own tiles: rootTile() since 6.4, tilingForScreen() before (gone after 6.8)
    function tilingAvailable() {
        return typeof Workspace.rootTile === "function" ||
               typeof Workspace.tilingForScreen === "function";
    }
    function rootTileFor(out) {
        if (typeof Workspace.rootTile === "function")
            return Workspace.rootTile(out, desktopOn(out));
        const tm = Workspace.tilingForScreen(out);
        return tm ? tm.rootTile : null;
    }

    // window classes of the open app windows (for "Always floating")
    function appClasses() {
        const out = [];
        const list = windows();
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            try {
                if (!w || w.deleted || !w.normalWindow || isExcluded(w)) continue;
                const c = String(w.resourceClass || "").toLowerCase();
                if (c && out.indexOf(c) < 0) out.push(c);
            } catch (e) { D.quiet("KWinAdapter", "window closing", e); }
        }
        return out.sort();
    }
    // ------------------------------------------------- placing a window
    // the rect in whole pixels, as KWin wants it
    function wholeRect(r) {
        return Qt.rect(Math.round(r.x), Math.round(r.y), Math.round(r.width), Math.round(r.height));
    }
    // ready to be put somewhere by the script: out of a KWin tile, not maximized
    function freeWindow(w) {
        leaveTile(w);
        try { if (w.maximizable && isMaximized(w, areaOf(w))) w.setMaximize(false, false); }
        catch (e) { D.error("adapter", "could not restore " + w.resourceClass, e); }
    }
    // free it and put it at r (whole pixels); returns the rect it was given
    function placeWindow(w, r) {
        let rc = wholeRect(r);
        try {                                   // never smaller than the app allows
            const min = w.minSize, f = G.fitMinSize(rc, min, areaOf(w));
            if (min && (f.width !== rc.width || f.height !== rc.height))
                rc = Qt.rect(f.x, f.y, f.width, f.height);
        } catch (e) { D.quiet("KWinAdapter", "no minimum size", e); }
        freeWindow(w);
        w.frameGeometry = rc;
        return rc;
    }

    // out of a KWin tile (also KWin's own tiles: unmanage first, then clear)
    function leaveTile(w) {
        let t = null;
        try { t = w.tile; } catch (e) { return; }
        if (!t) return;
        try {
            if (typeof t.unmanage === "function") t.unmanage(w);
        } catch (e) { D.quiet("KWinAdapter", "older KWin: no unmanage", e); }
        try {
            if (w.tile) w.tile = null;
        } catch (e) { D.error("tile", "could not leave KWin tile", e); }
    }
    function rectOf(g) { return G.rect(g.x, g.y, g.width, g.height); }
    function onCurrentDesktop(w) {
        if (w.onAllDesktops) return true;
        const list = w.desktops;
        if (!list || list.length === undefined || list.length === 0) return true;
        const cur = desktopOn(w.output);
        for (let i = 0; i < list.length; i++) {
            if (list[i] === cur) return true;
            try {
                if (cur && list[i] && list[i].id === cur.id) return true;
            } catch (e) { D.quiet("KWinAdapter", "desktop gone", e); }
        }
        return false;
    }
    function areaOf(w) {
        const out = w && w.output ? w.output : outputAt(cursor());
        const a = Workspace.clientArea(KWin.MaximizeArea, out, desktopOn(out));
        return G.rect(a.x, a.y, a.width, a.height);
    }
    // windows the magnet can stick to
    function otherRects(w, skip) {
        const out = [];
        const list = seenWindows(w);
        for (let i = 0; i < list.length; i++) {
            const o = list[i];
            if (skip && skip.some(function (s) { return sameWin(s, o); })) continue;
            out.push(rectOf(o.frameGeometry));
        }
        return out;
    }
    // windows you can see here (desktop, activity, not hidden, not covered
    // completely by a window above), bottom to top, without w
    function seenWindows(w) {
        const list = (Workspace.stackingOrder || []).filter(function (o) {
            return o && !sameWin(o, w) && !o.fullScreen && visibleApp(o); });
        const hidden = G.hiddenBelow(list.map(function (o) { return rectOf(o.frameGeometry); }));
        return list.filter(function (o, i) { return !hidden[i]; });
    }
    // Windows that are tiled on screen `output`: snapped by us and still in place,
    // or sitting against at least two edges of its free `area` (e.g. quick tiled).
    function dockedRects(w, area, output) {
        const out = [];
        const list = seenWindows(w);
        for (let i = 0; i < list.length; i++) {
            const o = list[i];
            if (o.output && output && !sameOutput(o.output, output)) continue;
            const g = o.frameGeometry;
            const rec = snaps.byId(String(o.internalId));
            if (rec && sameRect(g, rec.rect)) { out.push(rectOf(g)); continue; }
            if (sameRect(g, area)) continue;                       // maximized: not a tile
            const tol = C.DOCKED_PX;
            const touches = (Math.abs(g.x - area.x) <= tol ? 1 : 0)
                          + (Math.abs(g.y - area.y) <= tol ? 1 : 0)
                          + (Math.abs(g.x + g.width - area.x - area.width) <= tol ? 1 : 0)
                          + (Math.abs(g.y + g.height - area.y - area.height) <= tol ? 1 : 0);
            if (touches >= 2) out.push(rectOf(g));
        }
        return out;
    }
    // ------------------------------------------------------------ swapping
    // The window under the cursor, from the top of the stack down.
    // KWin can hand out different objects for the same screen or window, so
    // they are compared by name / id, never with ===
    function sameOutput(a, b) {
        if (!a || !b) return false;
        try { return String(a.name) === String(b.name); } catch (e) { return false; }
    }
    function sameWin(a, b) {
        return !!a && !!b && String(a.internalId) === String(b.internalId);
    }
    function onCurrentActivity(w) {
        try {
            const list = w.activities;
            if (!list || list.length === 0) return true;
            const cur = String(Workspace.currentActivity || "");
            for (let i = 0; i < list.length; i++) if (String(list[i]) === cur) return true;
            return false;
        } catch (e) { return true; }
    }
    // A window you can actually see right now (no hidden, minimized,
    // closing or helper window, nothing from another desktop or activity).
    function visibleApp(o) {
        if (!o || o.deleted || !o.normalWindow || o.minimized) return false;
        try {
            if (o.hidden === true) return false;
        } catch (e) { D.quiet("KWinAdapter", "older KWin: no hidden", e); }
        try {
            if (typeof o.opacity === "number" && o.opacity < 0.05) return false;
        } catch (e) { D.quiet("KWinAdapter", "window closing", e); }
        return !isExcluded(o) && onCurrentDesktop(o) && onCurrentActivity(o);
    }
    // The visible window under the cursor, from the top of the stack down.
    // The dragged window itself never counts (compared by id, not object).
    // While a window is dragged the candidates are collected once (stacking
    // order and filters do not change during a drag); see beginDrag/endDrag.
    property var dragCandidates: null
    function beginDrag(skip) {
        const list = Workspace.stackingOrder || [];
        const out = [];
        for (let i = 0; i < list.length; i++)
            if (!sameWin(list[i], skip) && visibleApp(list[i])) out.push(list[i]);
        dragCandidates = out;
    }
    function endDrag() { dragCandidates = null; }

    function windowAt(p, skip) {
        const cached = dragCandidates !== null;
        const list = cached ? dragCandidates : (Workspace.stackingOrder || []);
        for (let i = list.length - 1; i >= 0; i--) {
            const o = list[i];
            if (!o || o.deleted || o.minimized || sameWin(o, skip)) continue;
            if (!cached && !visibleApp(o)) continue;
            const g = o.frameGeometry;
            if (p.x >= g.x && p.x < g.x + g.width && p.y >= g.y && p.y < g.y + g.height) return o;
        }
        return null;
    }

    // KWin knows it (maximizeMode 3 = both ways); only very old KWin: by size
    function isMaximized(w, area) {
        if (w && w.maximizeMode !== undefined) return w.maximizeMode === 3;
        return sameRect(w.frameGeometry, area);
    }
}
