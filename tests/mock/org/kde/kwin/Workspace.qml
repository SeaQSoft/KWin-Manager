pragma Singleton
import QtQuick
QtObject {
    id: ws
    property point cursorPos: Qt.point(960, 500)
    property QtObject scr: QtObject { property rect geometry: Qt.rect(0, 0, 1920, 1080); property string name: "DP-1" }
    // a second screen right of the first one, only there after addSecondScreen()
    property QtObject scr2: QtObject { property rect geometry: Qt.rect(1920, 0, 1920, 1080); property string name: "DP-2" }
    property var screens: [scr]
    function addSecondScreen() { screens = [scr, scr2]; }
    function removeSecondScreen() { screens = [scr]; }
    property var activeScreen: scr
    property var currentDesktop: null
    property string currentActivity: ""
    property QtObject testWin: FakeWindow {}
    property QtObject otherWin: FakeWindow { internalId: "{test-2}"; resourceClass: "dolphin"; frameGeometry: Qt.rect(1300, 300, 500, 400) }
    property QtObject thirdWin: FakeWindow { internalId: "{test-3}"; resourceClass: "konsole"; minimized: true; frameGeometry: Qt.rect(1300, 800, 500, 200) }
    // stands in for our own full-screen overlay (KWin lists it as a normal window)
    property QtObject overlayWin: FakeWindow { internalId: "{overlay}"; caption: "KWin Manager"; resourceClass: "kdesnaplayout"; frameGeometry: Qt.rect(0, 0, 1920, 1080) }
    // only in tests that need a fourth window (not in the stacking order by default)
    property QtObject fourthWin: FakeWindow { internalId: "{test-4}"; resourceClass: "dolphin"; frameGeometry: Qt.rect(200, 200, 700, 500) }
    property var stackingOrder: [thirdWin, otherWin, testWin]
    property var activeWindow: testWin
    signal windowAdded(var w)
    signal windowRemoved(var w)
    signal windowActivated(var w)
    // like KWin 6: a closed window stays in the stacking order (close
    // animation) but is gone from windowList
    function windowList() { return stackingOrder.filter(function (w) { return w && !w.deleted; }); }
    function closeWin(w) { w.deleted = true; windowRemoved(w); }
    property var raised: []
    function raiseWindow(w) { raised = raised.concat([w]); }
    function addWin(w) { w.deleted = false; windowAdded(w); }
    // KWin's own tiles: one manager per screen (only made when asked for)
    property bool tilingApi: true
    property var tileManagers: ({})
    property var tilingForScreen: function (out) { return tilesOf(out); }
    function tilesOf(out) {
        if (!tilingApi) return null;
        const k = out ? String(out.name) : "";
        if (!tileManagers[k]) {
            const c = Qt.createComponent("FakeTile.qml");
            const root = c.createObject(null, { absoluteGeometry: Qt.rect(0, 32, 1920, 1048) });
            tileManagers[k] = { rootTile: root };
        }
        return tileManagers[k];
    }
    // 32 px top panel on the first screen, none on the second
    property bool clientAreaBroken: false          // tests: KWin throws (window gone ...)
    function clientArea(a, out, d) {
        if (clientAreaBroken) throw new Error("clientArea broken (test)");
        return out && String(out.name) === "DP-2" ? Qt.rect(1920, 0, 1920, 1080) : Qt.rect(0, 32, 1920, 1048);
    }

    // ---- Plasma 6.7/6.8 (window placement and desktops)
    function currentDesktopForScreen(out) {
        const d = desktopOf[out ? String(out.name) : ""];
        return d === undefined ? currentDesktop : d;
    }
    property var desktopOf: ({})            // tests: screen name -> its own desktop
    function screenAt(p) {
        for (let i = 0; i < screens.length; i++) {
            const g = screens[i].geometry;
            if (p.x >= g.x && p.x < g.x + g.width && p.y >= g.y && p.y < g.y + g.height) return screens[i];
        }
        return activeScreen;
    }
    function windowAt(p, count) {
        const out = [];
        for (let i = stackingOrder.length - 1; i >= 0; i--) {
            const w = stackingOrder[i], g = w.frameGeometry;
            if (w.deleted || w.minimized || w.hidden) continue;
            if (p.x >= g.x && p.x < g.x + g.width && p.y >= g.y && p.y < g.y + g.height) out.push(w);
            if (count && count > 0 && out.length >= count) break;
        }
        return out;
    }
    // the way to KWin's tiles since 6.4; tilingForScreen is deprecated and gone after 6.8
    function rootTile(out, desktop) { const t = tilesOf(out); return t ? t.rootTile : null; }

    // ---- fake kglobalaccel
    // up to Plasma 6.6 a key somebody has is refused, since 6.7 both get it
    property bool keysExclusive: false
    property var shortcutTable: ({ "kwin/Quick Tile Window to the Left": [0x10000000 | 0x01000012],
                                   "plasmashell/Show Calendar": [0x04000000 | 0x08000000 | 0x46] })
    property var dbusLog: []
    property bool dbusBroken: false
    property string refuseKeyFor: ""        // setForeignShortcut fails for this action
    function key(id) { return id[0] + "/" + id[1]; }
    function registerDefault(name, code) {
        const t = Object.assign({}, shortcutTable);
        if (t["kwin/" + name] !== undefined) return;
        let free = code !== 0;
        if (keysExclusive) for (const n in t) if (t[n].indexOf(code) >= 0) free = false;
        t["kwin/" + name] = free ? [code] : [];
        shortcutTable = t;
    }
    property var otherLog: []
    function otherCall(c) {
        otherLog.push(c.service + " " + c.method + " " + JSON.stringify(c.arguments));
        if (c.service === "org.kde.KWin" && c.method.indexOf("Effect") >= 0) { effectCall(c); return; }
        c.finished([]);
    }
    // KWin's /Effects: which effects KWin knows and which run (tests change them)
    property var effectsKnown: ({ maximize: true })
    property var effectsLoaded: ({ maximize: true })
    function effectCall(c) {
        const id = c.arguments[0], loaded = Object.assign({}, effectsLoaded);
        if (c.method === "isEffectLoaded") { c.finished([!!loaded[id]]); return; }
        if (c.method === "isEffectSupported") { c.finished([!!effectsKnown[id]]); return; }
        if (c.method === "loadEffect") {
            if (effectsKnown[id]) loaded[id] = true;
            effectsLoaded = loaded; c.finished([!!effectsKnown[id]]); return;
        }
        if (c.method === "unloadEffect") { delete loaded[id]; effectsLoaded = loaded; }
        c.finished([]);
    }
    property var handlers: ({})
    function dbusAnswer(c) {
        const a = c.arguments;
        dbusLog.push(c.method + " " + JSON.stringify(a));
        if (dbusBroken) { c.failed(); return; }
        if (c.method === "shortcut") { c.finished([shortcutTable[key(a[0])] || []]); return; }
        if (c.method === "setForeignShortcut") {
            if (key(a[0]) === refuseKeyFor) { c.failed(); return; }
            const want = a[1] || [];
            const free = want.filter(function (k) {
                if (!ws.keysExclusive) return true;
                for (const n in shortcutTable) if (n !== key(a[0]) && shortcutTable[n].indexOf(k) >= 0) return false;
                return true;
            });
            const t = Object.assign({}, shortcutTable); t[key(a[0])] = free; shortcutTable = t;
            c.finished([]); return;
        }
        if (c.method === "unregister") {
            const t = Object.assign({}, shortcutTable); delete t[a[0] + "/" + a[1]]; shortcutTable = t;
            c.finished([true]); return;
        }
        if (c.method === "getGlobalShortcutsByKey") {
            const out = [];
            for (const n in shortcutTable) if (shortcutTable[n].indexOf(a[0]) >= 0) {
                const p = n.split("/");
                out.push([p[1], p[1], p[0], p[0] === "kwin" ? "KWin" : p[0], "default", "Default", shortcutTable[n], []]);
            }
            c.finished([out]); return;
        }
        c.failed();
    }
}
