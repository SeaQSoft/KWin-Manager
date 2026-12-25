import QtQuick
import ".."
import "../view"
import "../../code/debug.js" as D
import "../../code/keys.js" as K

// The settings editor window: open/close, moving, resizing, maximizing.
QtObject {
    id: editor
    required property EditorDialog dialog      // the window
    required property KWinAdapter adapter
    required property ScreenState screen
    required property ShortcutService shortcuts
    required property DecorationReader deco
    required property CommandRouter commands
    // ---------------------------------------------------------- editor window
    // Frameless window with its own title bar. A normally decorated window
    // was tried: KWin never activates its own internal windows, so the
    // decoration stays grey (inactive) and offers no maximize. Drawing the
    // buttons ourselves from the active decoration theme looks better.
    property int dlgW: 1200
    property int dlgH: 880
    property bool dlgMaximized: false
    property var dlgSaved: null
    property var dlgDrag: null
    readonly property int dlgMinW: 680
    readonly property int dlgMinH: 420
    function openSettings() {
        deco.readDecoration();
        if (dialog.visible) {
            const ew = editorWindow();
            try {
                if (ew && ew.minimized) ew.minimized = false;
            } catch (e) { D.quiet("EditorWindow", "editor window closing", e); }
            try { dialog.showNormal(); } catch (e) { D.error("editor", "not shown", e); }
            try {
                dialog.raise(); dialog.requestActivate();
            } catch (e) { D.error("editor", "not brought to the front", e); }
            return;
        }
        screen.refreshScreen(adapter.outputAt(adapter.cursor()));
        dlgMaximized = false;
        dlgW = Math.min(screen.areaGeo.width,
                Math.max(dlgMinW, Math.min(1200, Math.round(screen.areaGeo.width * 0.92))));
        dlgH = Math.min(screen.areaGeo.height,
                Math.max(dlgMinH, Math.min(880, Math.round(screen.areaGeo.height * 0.92))));
        dialog.x = Math.round(screen.areaGeo.x + (screen.areaGeo.width - dlgW) / 2);
        dialog.y = Math.round(screen.areaGeo.y + (screen.areaGeo.height - dlgH) / 2);
        // a resize by KWin replaces these bindings; bring them back
        dialog.host.width = Qt.binding(() => editor.dlgW);
        dialog.host.height = Qt.binding(() => editor.dlgH);
        dialog.visible = true;
        shortcuts.readAll(K.ACTIONS, commands.shortcutText);
        try { dialog.raise(); dialog.requestActivate(); } catch (e) {
            D.error("editor", "not brought to the front", e);
        }
    }
    function closeSettings() {
        dialog.visible = false;
        dlgDrag = null;
    }
    function beginWindowDrag(at) {
        const c = at || adapter.cursor();
        const ew = editorWindow();
        let g = { x: dialog.x, y: dialog.y, width: dlgW, height: dlgH };
        try {
            if (ew && ew.frameGeometry.width > 0) g = ew.frameGeometry;
        } catch (e) { D.quiet("EditorWindow", "editor window closing", e); }
        dlgDrag = { cx: c.x, cy: c.y, x: Math.round(g.x), y: Math.round(g.y),
                w: Math.round(g.width), h: Math.round(g.height), win: ew };
        raiseEditor();
    }
    function endWindowDrag() { dlgDrag = null; }
    function moveWindow() {
        if (!dlgDrag) return;
        const c = adapter.cursor();
        if (dlgMaximized) {
            // dragging a maximized window restores it under the cursor
            const rel = (dlgDrag.cx - dialog.x) / Math.max(1, dlgW);
            dlgMaximized = false;
            const ew = dlgDrag.win;
            if (dlgSaved) setEditorGeometry(Math.round(c.x - dlgSaved.w * rel), dialog.y,
                    dlgSaved.w, dlgSaved.h);
            dlgDrag = { cx: c.x, cy: c.y, x: Math.round(c.x - dlgW * rel), y: dialog.y,
                    w: dlgW, h: dlgH, win: ew };
        }
        dialog.x = Math.round(dlgDrag.x + c.x - dlgDrag.cx);
        dialog.y = Math.round(Math.max(screen.virtGeo.y, dlgDrag.y + c.y - dlgDrag.cy));
    }
    // mode bits: 1 right, 2 bottom, 4 left, 8 top
    function resizeWindow(mode, at) {
        if (!dlgDrag) return;
        const c = at || adapter.cursor();
        const dx = c.x - dlgDrag.cx, dy = c.y - dlgDrag.cy;
        let x = dlgDrag.x, y = dlgDrag.y, w = dlgDrag.w, h = dlgDrag.h;
        if (mode & 1) w = Math.max(dlgMinW, Math.round(dlgDrag.w + dx));
        if (mode & 2) h = Math.max(dlgMinH, Math.round(dlgDrag.h + dy));
        if (mode & 4) { w = Math.max(dlgMinW, Math.round(dlgDrag.w - dx)); x = dlgDrag.x +
                dlgDrag.w - w; }
        if (mode & 8) { h = Math.max(dlgMinH, Math.round(dlgDrag.h - dy)); y = dlgDrag.y +
                dlgDrag.h - h; }
        setEditorGeometry(x, y, w, h);
    }
    // the editor as KWin sees it (found by its title)
    function editorWindow() {
        try {
            const list = adapter.windows();
            for (let i = 0; i < list.length; i++)
                if (String(list[i].caption ||
                        "") === String(dialog.title)) return list[i];
        } catch (e) { D.quiet("EditorWindow", "window list changing", e); }
        return null;
    }
    function raiseEditor() {
        const ew = editorWindow();
        if (ew) adapter.raise(ew);
        try { dialog.raise(); } catch (e) { D.error("editor", "not raised", e); }
    }
    // Size and position go through KWin itself (like for any other window)
    // and through the dialog, whichever of the two gets there first.
    function setEditorGeometry(x, y, w, h) {
        dlgW = w; dlgH = h;
        dialog.x = x; dialog.y = y;
        const ew = (dlgDrag && dlgDrag.win) || editorWindow();
        try {
            if (ew) ew.frameGeometry = Qt.rect(x, y, w, h);
        } catch (e) { D.quiet("EditorWindow", "editor window closing", e); }
    }
    function toggleMaximize() {
        if (!dlgMaximized) {
            dlgSaved = { x: dialog.x, y: dialog.y, w: dlgW, h: dlgH };
            screen.refreshScreen(adapter.outputAt(Qt.point(dialog.x + 20,
                    dialog.y + 20)));
            const ag = screen.areaGeo;
            setEditorGeometry(ag.x, ag.y, ag.width, ag.height);
            dlgMaximized = true;
        } else {
            dlgMaximized = false;
            if (dlgSaved) setEditorGeometry(dlgSaved.x, dlgSaved.y, dlgSaved.w, dlgSaved.h);
        }
    }
}
