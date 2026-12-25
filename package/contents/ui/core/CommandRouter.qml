import QtQuick
import ".."
import "../../code/debug.js" as D
import QtQml.Models
import org.kde.kwin
import "../../code/layouts.js" as L
import "../../code/i18n.js" as I
import "../../code/keys.js" as K

// Keyboard shortcuts: registers every action with KWin and runs it (runAction).
Item {
    visible: false
    id: commands
    required property SettingsStore settings
    required property KWinAdapter adapter
    required property Modes modes
    required property SnapMemory snaps
    required property Tiler tiling
    required property SwapController swap
    required property SnapBarController bar
    required property Snapper snapper
    required property DragMachine drag
    required property PickerController picker
    // a short note on screen (mode switched, setting toggled ...)
    signal message(string text)

    // ------------------------------------------------------- keyboard shortcuts
    // Every action is a KWin global shortcut. The sequence here is only the
    // default; KDE keeps the user's choice (System Settings → Shortcuts, or the
    // Keyboard page of the editor, which talks to kglobalaccel directly).
    function shortcutText(a) { return I.tr("KWin Manager: %1", I.tr(a.text)); }
    Instantiator {
        model: K.ACTIONS
        delegate: ShortcutHandler {
            required property var modelData
            name: modelData.id
            text: commands.shortcutText(modelData)
            sequence: K.defaultText(modelData)
            onActivated: commands.runAction(modelData.id)
        }
    }
    function modeText() {
        return modes.tilingMode ? I.tr("Mode 2 – Automatic tiling") :
                I.tr("Mode 1 – Snap bar and screen edges");
    }
    // The mode shortcut: switches between snapping and tiling. Only possible
    // when both sides are switched on; otherwise it just shows what runs.
    function switchMode() {
        if (modes.modesAvailable) {
            settings.tileMode = !settings.tileMode;
            settings.save();
        }
        message(modeText());
    }
    function toggleSetting(key) {
        settings[key] = !settings[key];
        settings.save();
    }
    function runAction(id) {
        D.info("keys", id + " (mode " + (modes.tilingMode ? 2 : 1) + ")");
        if (!settings.keysEnabled) return;
        const toggles = { KWinManagerToggle: "snapEnabled",
                KWinManagerToggleEdges: "edgeEnabled",
                          KWinManagerToggleMagnet: "magnetEnabled" };
        if (toggles[id]) return toggleSetting(toggles[id]);
        if (id === "KWinManagerDemo") return bar.demoBar();
        if (id === "KWinManagerModeSwitch") return switchMode();
        if (id === "KWinManagerTileToggle") {
            toggleSetting("tileEnabled");
            const on = settings.tileEnabled ? "Automatic tiling on" : "Automatic tiling off";
            return message(I.tr(on) + " · " + modeText());
        }
        if (id.indexOf("KWinManagerTile") === 0) return tilingAction(id);
        if (K.SWAPS[id]) return settings.swapEnabled ? swap.swapDirection(K.SWAPS[id]) :
                undefined;
        const w = adapter.activeWindow();
        if (adapter.isEligible(w)) windowAction(id, w);
    }

    // tiling keys only do something while tiling runs
    function tilingAction(id) {
        if (!modes.tilingMode) return;
        const t = tiling.actions, aw = adapter.activeWindow();
        const all = {
            KWinManagerTileCycle: function () { t.cycleLayout(); },
            KWinManagerTileGrow: function () { t.changeRatio(5); },
            KWinManagerTileShrink: function () { t.changeRatio(-5); },
            KWinManagerTileMoreMain: function () { t.changeMasters(1); },
            KWinManagerTileLessMain: function () { t.changeMasters(-1); }
        };
        const forWindow = {
            KWinManagerTileForward: function () { t.moveInOrder(aw, 1); },
            KWinManagerTileBack: function () { t.moveInOrder(aw, -1); },
            KWinManagerTileFloat: function () { t.toggleFloat(aw); },
            KWinManagerTileMain: function () { t.promote(aw); }
        };
        if (all[id]) all[id]();
        else if (forWindow[id] && adapter.isEligible(aw)) forWindow[id]();
    }

    // snapping keys for the active window
    function windowAction(id, w) {
        // In mode 2 a tiled window belongs to the tiling: the snapping keys leave
        // it alone. Swapping has its own keys, the same in both modes.
        if (modes.tilingMode && tiling.isTiled(w)) {
            D.info("keys", id + ": tiled window, snapping keys do nothing in mode 2");
            return;
        }
        // a geometry still being re-applied from an earlier snap must not undo this
        drag.cancelPlaceAgain(w);
        const area = adapter.areaOf(w), g = w.frameGeometry;
        const rec = snaps.get(w);
        const inPlace = rec && adapter.sameRect(g, rec.rect);
        // a tiled window that gets snapped, centered or maximized by key leaves the tiling
        const leaves = K.ZONES[id] || id === "KWinManagerCenter" ||
                id === "KWinManagerMaximize";
        if (leaves && tiling.isTiled(w)) tiling.floatByHand(w);
        if (K.ZONES[id]) {
            // the size to come back to: the one before the first snap
            const pre = inPlace ? { w: rec.w, h: rec.h }
                                : (adapter.isMaximized(w, area) ? null :
                                        { w: g.width, h: g.height });
            const cfg = settings;
            snapper.snap(w, L.targetRect(area, K.ZONES[id], cfg.windowGap, cfg.edgeMargin), pre);
            if (cfg.pickerKeys) picker.offer(w, null);
        } else if (id === "KWinManagerMaximize") {
            const max = adapter.isMaximized(w, area);
            try { w.setMaximize(!max, !max); } catch (e) { D.error("keys", "maximize", e); }
        } else if (id === "KWinManagerCenter") {
            centerWindow(w, area, g);
        } else if (id === "KWinManagerRestore") {
            restoreWindow(w, area, g, inPlace ? rec : null);
        }
    }

    function centerWindow(w, area, g) {
        let cw = g.width, ch = g.height;
        if (cw > area.width * 0.9 || ch > area.height * 0.9) {
            cw = Math.round(area.width * 2 / 3);
            ch = Math.round(area.height * 2 / 3);
        }
        adapter.placeWindow(w, { x: area.x + (area.width - cw) / 2,
                y: area.y + (area.height - ch) / 2, width: cw, height: ch });
        snaps.remove(w);
    }

    // back to the size before snapping (rec), or out of maximized
    function restoreWindow(w, area, g, rec) {
        if (rec) {
            const cx = g.x + g.width / 2, cy = g.y + g.height / 2;
            const x = Math.max(area.x,
                    Math.min(Math.round(cx - rec.w / 2), area.x + area.width - rec.w));
            const y = Math.max(area.y,
                    Math.min(Math.round(cy - rec.h / 2), area.y + area.height - rec.h));
            w.frameGeometry = Qt.rect(x, y, rec.w, rec.h);
            snaps.remove(w);
        } else if (adapter.isMaximized(w, area)) {
            try { w.setMaximize(false, false); } catch (e) { D.error("keys", "restore", e); }
        }
    }
}
