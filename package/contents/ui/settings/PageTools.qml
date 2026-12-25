import QtQuick
import "../../code/i18n.js" as I
import "../../code/keys.js" as K

// The pages of the settings window and what the sidebar, the headers and the
// search need to know about them; resetting with Undo.
// `win`: the SettingsPage, `pages`: its StackLayout, `toast`: the message.
QtObject {
    id: tools
    required property Item win
    required property Item pages
    required property Item toast

    // p: page, h: section title above, f: feature switch, side: paused in the
    // other mode ("snap" / "tile"), c: tile color
    readonly property var nav: [
        { p: "overview", t: I.tr("Overview"), i: "go-home", c: "#5f6b7a" },
        { h: I.tr("Snapping") },
        { p: "snapbar", t: I.tr("Snap Bar"), i: "preferences-system-windows", c: "#2474d8",
          f: "snapEnabled", side: "snap" },
        { p: "edges", t: I.tr("Screen Edges"), i: "transform-move", c: "#7a50cf",
          f: "edgeEnabled", side: "snap" },
        { p: "picker", t: I.tr("Window Picker"), i: "window-duplicate", c: "#b83280",
          f: "pickerEnabled", side: "snap" },
        { h: I.tr("Tiling") },
        { p: "tiling", t: I.tr("Tiling"), i: "view-grid", c: "#1f8a55",
          f: "tileEnabled", side: "tile" },
        { h: I.tr("Both Modes") },
        { p: "magnet", t: I.tr("Window Magnet"), i: "snap-bounding-box", c: "#cc3d4a",
          f: "magnetEnabled" },
        { p: "swap", t: I.tr("Swap Windows"), i: "exchange-positions", c: "#c2620e",
          f: "swapEnabled" },
        { p: "shortcuts", t: I.tr("Shortcuts"), i: "preferences-desktop-keyboard-shortcut",
          c: "#5f6b7a", f: "keysEnabled" },
        { h: I.tr("Setup") },
        { p: "layouts", t: I.tr("Layouts"), i: "view-split-left-right", c: "#12808f" },
        { p: "general", t: I.tr("General"), i: "configure", c: "#5f6b7a" },
        { air: true },
        { p: "about", t: I.tr("About"), i: "help-about", c: "#5f6b7a" }
    ]
    function entry(p) { return nav.find((n) => n.p === p) || { t: "", i: "", c: "#5f6b7a" }; }
    // "" on, "off", "paused"
    function status(p) {
        const n = entry(p);
        if (!n.f) return "";
        if (!win.cfg[n.f]) return "off";
        if (n.side === "snap" && win.vm.tilingMode) return "paused";
        if (n.side === "tile" && !win.vm.tilingMode) return "paused";
        return "";
    }

    // ------------------------------------------------------------ resetting
    function resetOne(key, label) {
        const old = win.cfg[key];
        win.cfg[key] = win.vm.defaults[key];
        toast.show(I.tr("%1 reset", label), function () { win.cfg[key] = old; });
    }
    function restoreKeys(keys) {
        const old = {};
        keys.forEach(function (k) { old[k] = win.cfg[k]; win.cfg[k] = win.vm.defaults[k]; });
        toast.show(I.tr("Defaults restored"), function () {
            for (const k in old) win.cfg[k] = old[k];
        });
    }

    // --------------------------------------------------------------- search
    property var rows: []
    function register(r) { rows.push(r); }
    function unregister(r) { rows = rows.filter((x) => x !== r); }
    function pageOf(item) {
        for (let it = item; it; it = it.parent) if (it.parent === pages) return it;
        return null;
    }
    function cardOf(item) {
        for (let it = item.parent; it; it = it.parent) if (it.isCard) return it.title;
        return "";
    }
    // every row and page whose words contain all words of `q`, best first
    function search(q) {
        const words = String(q).toLowerCase().split(/\s+/).filter((w) => w);
        if (!words.length) return [];
        const out = [];
        nav.forEach(function (n) {
            if (n.p && words.every((w) => n.t.toLowerCase().indexOf(w) >= 0))
                out.push({ page: n.p, text: n.t, sub: "", row: null, score: 10 });
        });
        // every shortcut action, also those on a tab not shown right now
        K.ACTIONS.forEach(function (a) {
            const t = I.tr(a.text), keys = (win.vm.shortcuts.keys[a.id] || []).map(K.toText);
            const hay = (t + " shortcut key " + keys.join(" ")).toLowerCase();
            if (words.every((w) => hay.indexOf(w) >= 0))
                out.push({ page: "shortcuts", text: t, act: a.id, row: null, score: -1,
                           sub: keys.length ? keys.join("  ") : entry("shortcuts").t });
        });
        rows.forEach(function (r) {
            const page = pageOf(r);
            if (!page || !r.text || r.action) return;
            const n = entry(page.objectName), card = cardOf(r);
            const hay = (r.text + " " + r.desc + " " + r.keywords + " " + card + " " + n.t)
                    .toLowerCase();
            if (!words.every((w) => hay.indexOf(w) >= 0)) return;
            const t = r.text.toLowerCase();
            out.push({ page: page.objectName, text: r.text, row: r,
                       sub: n.t + (card && card !== n.t ? " › " + card : ""),
                       score: (t.indexOf(words[0]) === 0 ? 4 : 0) +
                              (words.every((w) => t.indexOf(w) >= 0) ? 2 : 0) });
        });
        out.sort((a, b) => b.score - a.score);
        return out.slice(0, 40);
    }
    // open the page of a result, scroll to its row and let it light up
    function jump(res) {
        win.openPageNamed(res.page);
        if (res.act) {                        // a key row: its tab first, then the row
            const pg = Array.from(pages.children).find((c) => c.objectName === "shortcuts");
            if (pg) pg.tab = pg.tabOf(res.act);
            Qt.callLater(function () {
                const r = rows.find((x) => x.action && x.action.id === res.act);
                if (r) reveal(r, 2);
            });
        }
        else if (res.row) Qt.callLater(reveal, res.row, 2);
    }
    function reveal(row, tries) {
        const pg = pageOf(row);
        if (pg && typeof pg.revealRow === "function") pg.revealRow(row);
        let folded = false;
        for (let it = row.parent; it; it = it.parent)
            if (it.isAdvanced && !it.open) { it.open = true; folded = true; }
        if ((folded || !row.visible) && tries > 0) { Qt.callLater(reveal, row, tries - 1); return; }
        const f = pg ? pg.contentItem : null;
        if (f && f.contentItem) {
            const y = row.mapToItem(f.contentItem, 0, 0).y;
            f.contentY = Math.max(0, Math.min(f.contentHeight - f.height,
                    y - f.height / 2 + row.height / 2));
        }
        row.flashing = true;
    }
}
