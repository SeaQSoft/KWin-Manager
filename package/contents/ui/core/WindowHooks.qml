import QtQuick
import ".."
import org.kde.kwin
import "../../code/debug.js" as D

// Hooks every window (move/resize signals, state changes) and follows the
// workspace: windows coming and going, the active window, the cursor.
// Handlers are kept per window and disconnected when the script unloads,
// otherwise windows keep calling into a destroyed script after a reload.
// `drag` is DragMachine.qml.
Item {
    id: hooks
    visible: false
    required property DragMachine drag
    required property Tiler tiling
    required property SwapController swap
    required property MagnetController magnet
    required property SnapMemory snaps
    required property ScreenState screen
    property bool alive: true             // false once the script stops

    property var hooked: ({})
    property var hookFns: ({})

    function hookWindow(w) {
        if (!w) return;
        const id = String(w.internalId);
        if (hooked[id]) return;
        hooked[id] = true;
        const fns = {
            w: w,
            started: function () { if (hooks.alive) drag.onMoveStarted(w); },
            stepped: function (r) { if (hooks.alive) drag.onStepped(w, r); },
            finished: function () { if (hooks.alive) drag.onMoveFinished(w); },
            state: function () { if (hooks.alive) hooks.windowStateChanged(w); },
            sigs: []
        };
        hookFns[id] = fns;
        const sigs = ["minimizedChanged", "outputChanged", "desktopsChanged", "fullScreenChanged",
                      "maximizedChanged"];
        for (let i = 0; i < sigs.length; i++) {
            try {
                if (w[sigs[i]]) { w[sigs[i]].connect(fns.state); fns.sigs.push(sigs[i]); }
            } catch (e) { D.quiet("WindowHooks", "older KWin: signal missing", e); }
        }
        w.interactiveMoveResizeStarted.connect(fns.started);
        w.interactiveMoveResizeStepped.connect(fns.stepped);
        w.interactiveMoveResizeFinished.connect(fns.finished);
    }

    function unhookAll() {
        for (const id in hookFns) {
            const f = hookFns[id];
            try {
                f.w.interactiveMoveResizeStarted.disconnect(f.started);
                f.w.interactiveMoveResizeStepped.disconnect(f.stepped);
                f.w.interactiveMoveResizeFinished.disconnect(f.finished);
                for (let i = 0; i < f.sigs.length; i++) f.w[f.sigs[i]].disconnect(f.state);
            } catch (e) { D.quiet("WindowHooks", "window already gone", e); }
        }
        hookFns = ({});
        hooked = ({});
    }

    function windowStateChanged(w) {
        if (tiling.active && !tiling.applying) tiling.schedule();
    }

    // a window is gone: forget it everywhere
    function forget(w) {
        const id = String(w.internalId);
        delete hooked[id];
        delete hookFns[id];
        snaps.removeId(id);
        drag.forget(w);
        magnet.forget(w);
        swap.forget(w);
        tiling.untrack(w);
        tiling.schedule();
    }

    Connections {
        target: Workspace
        function onWindowAdded(w) {
            hooks.hookWindow(w);
            hooks.tiling.revive(w);
            if (hooks.tiling.active) { hooks.tiling.schedule();
                    hooks.drag.retileLate(); }
        }
        function onWindowRemoved(w) { hooks.forget(w); }
        function onScreensChanged() { hooks.screen.refreshVirtual(); }
    }
    // the cursor is only followed while a window is dragged (not on every
    // mouse move of the whole session)
    Connections {
        target: Workspace
        enabled: !!hooks.drag.dragWin
        function onCursorPosChanged() { hooks.drag.updateDrag(); }
    }
    // the script stops: no signal may point into it any more
    Component.onDestruction: { alive = false; unhookAll(); }
}
