import QtQuick
import QtQml.Models
import "../../code/debug.js" as D
import "../../code/layouts.js" as L

// The snap layouts: load, save, reset (stored as JSON in the settings).

QtObject {
    id: layouts
    required property SettingsStore settings
    required property ListModel layoutModel     // the layouts
    signal changed()                       // the snap bar has to be built again

    function loadLayouts() {
        layoutModel.clear();
        let arr = null;
        try {
            arr = settings.layoutsJson ? JSON.parse(settings.layoutsJson) : null;
        } catch (e) { arr = null; }
        if (!Array.isArray(arr) || arr.length === 0) arr = L.defaultLayouts();
        const renamed = {};          // old reference "zones:<name>" -> "zones:<uid>"
        for (let i = 0; i < arr.length; i++) {
            const l = arr[i];
            if (!l.uid) { l.uid = newUid(); renamed["zones:" + l.name] = "zones:" + l.uid; }
            layoutModel.append({
                uid: String(l.uid),
                name: String(l.name || "Layout"),
                shown: l.shown !== false,
                tree: typeof l.tree === "string" ? l.tree : JSON.stringify(l.tree)
            });
        }
        if (Object.keys(renamed).length) { moveRefs(renamed); saveLayouts(); }
        else changed();
    }
    // Own layouts are known by a fixed id, so renaming one keeps it in use
    // for automatic tiling (layout and rules by window count).
    function newUid() {
        return "l" + Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36);
    }
    function moveRefs(map) {
        const cfg = settings;
        if (map[cfg.tileLayout]) cfg.tileLayout = map[cfg.tileLayout];
        try {
            const rules = JSON.parse(cfg.tileRules || "[]");
            let moved = false;
            for (let i = 0; i < rules.length; i++)
                if (rules[i] && map[rules[i].l]) { rules[i].l = map[rules[i].l]; moved = true; }
            if (moved) cfg.tileRules = JSON.stringify(rules);
        } catch (e) { D.error("layouts", "tiling rules not updated", e); }
    }
    function saveLayouts() {
        const arr = [];
        for (let i = 0; i < layoutModel.count; i++) {
            const o = layoutModel.get(i);
            arr.push({ uid: o.uid, name: o.name, shown: o.shown, tree: o.tree });
        }
        settings.layoutsJson = JSON.stringify(arr);
        dropRefs(arr);
        settings.save();
        changed();
    }
    // a deleted layout leaves the tiling: its rules go, the layout falls back
    function dropRefs(arr) {
        const cfg = settings, known = {};
        arr.forEach(function (l) { known["zones:" + l.uid] = true; });
        const gone = function (ref) { return /^zones:/.test(ref || "") && !known[ref]; };
        if (gone(cfg.tileLayout)) cfg.tileLayout = "tile";
        try {
            const rules = JSON.parse(cfg.tileRules || "[]");
            const kept = rules.filter(function (r) { return r && !gone(r.l); });
            if (kept.length !== rules.length) cfg.tileRules = JSON.stringify(kept);
        } catch (e) { D.error("layouts", "tiling rules not checked", e); }
    }
    function resetLayouts() {
        // defaults that still have an older random id keep their place in rules
        const map = {}, fresh = L.defaultLayouts();
        for (let i = 0; i < layoutModel.count; i++) {
            const o = layoutModel.get(i);
            const d = fresh.find(function (f) { return f.name === o.name; });
            if (d && d.uid !== o.uid) map["zones:" + o.uid] = "zones:" + d.uid;
        }
        if (Object.keys(map).length) moveRefs(map);
        settings.layoutsJson = "";
        loadLayouts();
        saveLayouts();
    }
}
