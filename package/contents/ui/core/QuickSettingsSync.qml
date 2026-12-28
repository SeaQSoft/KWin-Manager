import QtQuick
import ".."
import "../../code/keys.js" as K
import "../../code/defaults.js" as Def
import "../../code/quick.js" as Q
import "../../code/constants.js" as C

// The quick menu (gear icon in System Settings): reads it from kwinrc, opens the
// editor, writes the current values back, one-time key migrations.
Item {
    visible: false
    id: quick
    required property SettingsStore settings
    required property KwinConfig kwinrc
    required property ShortcutService shortcuts
    required property CommandRouter commands
    required property KeyMigration keyMigration
    signal message(string text)             // a short note on screen

    // ------------------------------------------------- quick menu (gear icon)
    // System Settings writes the quick menu into kwinrc but neither restarts
    // the script nor refreshes KWin.readConfig(). So kwinrc is polled directly.
    // Flipping "OpenSettings" (the big button) opens the editor.
    // value of one quick-menu entry; missing = the default from main.xml
    function quickValue(key, def) {
        const v = kwinrc.readUser("Script-kwinmanager/" + key, "");
        if (v === "") return def;
        if (typeof def === "boolean") return v === true || String(v).toLowerCase() === "true";
        const n = parseInt(v, 10);
        return isNaN(n) ? def : n;
    }
    // The quick menu writes kwinrc; the editor writes kwinmanager.ini. A
    // quick value only wins when it really changed since we last looked, so
    // a stale value shown in the dialog never undoes a change made in the editor.
    // key in kwinrc -> setting; the default comes from code/defaults.js
    readonly property var quickKeys: [
        ["ThemeMode", "themeMode"], ["SnapEnabled", "snapEnabled"], ["EdgeEnabled", "edgeEnabled"],
        ["MagnetEnabled", "magnetEnabled"], ["KeysEnabled", "keysEnabled"],
        ["SwapEnabled", "swapEnabled"], ["TileEnabled", "tileEnabled"], ["TileMode", "tileMode"]
    ].map(function (p) {
        const d = Def.values[p[1]];
        return { k: p[0], c: p[1], d: d === undefined ? false : d };
    })
    // returns true when the editor should open
    function pollQuick() {
        kwinrc.syncUser();
        let last = null;
        try { last = settings.lastQuick ? JSON.parse(settings.lastQuick) : null; }
        catch (e) { last = null; }
        const now = {};
        for (let i = 0; i < quickKeys.length; i++) now[quickKeys[i].k] = quickValue(quickKeys[i].k,
                quickKeys[i].d);
        const r = takeOver(now, last);
        // the big button counts up every time it is clicked
        let open = false;
        const count = quickValue("OpenCounter", 0);
        if (count !== settings.lastOpenCount) {
            open = settings.lastOpenCount !== -1;
            settings.lastOpenCount = count;
            r.dirty = true;
        }
        if (r.dirty ||
                r.changed) settings.save();
        if (r.changed && last !== null) message(commands.modeText());
        return open;
    }

    // values changed in the quick menu go into the settings.
    // { changed: a setting changed, dirty: lastQuick needs saving }
    function takeOver(now, last) {
        let changed = false, dirty = false;
        // our own write may not have reached kwinrc yet: wait for it (or give
        // up after a few seconds) instead of taking the old values back
        if (quickPending) {
            if (JSON.stringify(now) === quickPending.js) quickPending = null;
            else if (Date.now() - quickPending.t < 5000) return { changed: false, dirty: false };
            else { quickPending = null; last = now; dirty = true; }
        }
        for (let i = 0; i < quickKeys.length; i++) {
            const q = quickKeys[i], v = now[q.k];
            if (last === null) { dirty = true; continue; }        // first look: only remember
            if (last[q.k] === v) continue;
            dirty = true;
            if (settings[q.c] !== v) { settings[q.c] = v; changed = true; }
        }
        if (dirty) settings.lastQuick = JSON.stringify(now);
        return { changed: changed, dirty: dirty };
    }
    // Editor and shortcuts -> quick settings. KWin scripts cannot write config
    // files, and rewriting kwinrc by hand would risk breaking it. Plasma's
    // scripting interface writes it through KConfig, so the quick menu always
    // shows the real values. Without plasmashell this simply does nothing.
    property PlasmaScript quickWriter: PlasmaScript {}
    property var quickPending: null
    // the mode key as text for the quick settings ("Ctrl+Alt+A")
    property string lastModeKey: ""
    function modeKeyText() {
        const k = shortcuts.keys["KWinManagerModeSwitch"];
        if (k === undefined) return lastModeKey ||
                K.toText(K.defaultKey(K.actionById("KWinManagerModeSwitch")));
        return k.length ? k.map(K.toText).join(", ") : "–";
    }
    Connections {
        target: shortcuts
        function onKeysChanged() { quick.writeQuickSoon(); }
    }
    // Once: the mode key moves from Ctrl+Alt+Space to Ctrl+Alt+A, which
    // "Automatic tiling on/off" had before. A key you chose yourself stays.
    function migrateKeys() {
        const mode = K.actionById("KWinManagerModeSwitch"),
                tile = K.actionById("KWinManagerTileToggle");
        if (settings.keysVersion >= 2) { shortcuts.read(mode.id,
                commands.shortcutText(mode)); return; }
        shortcuts.enqueue({ method: "shortcut",
                id: shortcuts.actionIdFor(mode.id, commands.shortcutText(mode)),
                cb: function (ok, reply) {
            if (!ok) return;          // kglobalaccel not there: try again next start
            const codes = shortcuts.codesOf(reply);
            const old = K.CTRL | K.ALT | 0x20;
            if (codes.length === 0 || (codes.length === 1 && codes[0] === old)) {
                shortcuts.assign(tile.id, commands.shortcutText(tile), 0);
                shortcuts.assign(mode.id, commands.shortcutText(mode),
                        K.CTRL | K.ALT | 0x41);
            } else shortcuts.setKeys(mode.id, codes);
            settings.keysVersion = 2;
            settings.save();
        } });
    }
    function startMigration() { migrateTimer.start(); }
    Timer { id: migrateTimer; interval: C.MIGRATE_DELAY_MS;
            onTriggered: { quick.migrateTune();
                    keyMigration.moveKeys(quick.migrateKeys); } }
    // Once per step: old default values get the new ones; values you set
    // yourself stay.
    function migrateTune() {
        const cfg = settings, v = cfg.tuneVersion;
        if (v >= 5) return;
        if (v < 1) {          // the magnet held too hard
            if (cfg.magnetDistance === 16) cfg.magnetDistance = 10;
            if (cfg.magnetResist === 48) cfg.magnetResist = 24;
        }
        if (v < 2) cfg.swapOwnDepth = true;      // 2.4.4: on by default (2.4.3 had it off)
        // "new windows take the main place" was an own switch before
        if (v < 3 && cfg.tileInsert === 0 && String(cfg.value("tileNewFirst", "")) === "true")
            cfg.tileInsert = 1;
        // update 4: KWin's own tiles (experimental) off once - KWin pulled windows
        // back into its tiles in mode 1. Anyone can switch it on again.
        if (v < 4) cfg.tileKwinTiles = false;
        if (v < 5) {          // the snap bar's new look: bigger layouts, further from the edge
            if (cfg.thumbWidth === 72) cfg.thumbWidth = 96;
            if (cfg.slideDistance === 12) cfg.slideDistance = 24;
        }
        cfg.tuneVersion = 5;
        cfg.save();
    }
    function writeQuickSoon() { quickWriteTimer.restart(); }
    Timer { id: quickWriteTimer; interval: C.QUICK_WRITE_MS; onTriggered: quick.writeQuick() }
    function writeQuick() {
        const now = {};
        for (let i = 0; i < quickKeys.length; i++) {
            const q = quickKeys[i];
            now[q.k] = typeof q.d === "boolean" ? !!settings[q.c] :
                    (parseInt(settings[q.c], 10) || 0);
        }
        const js = JSON.stringify(now);
        const mk = modeKeyText();
        if (js === settings.lastQuick && mk === lastModeKey) return;
        const script = Q.writeScript(now, mk);
        if (!quickWriter.run(script)) return;
        // what we wrote is not a change made in the quick menu
        lastModeKey = mk;
        settings.lastQuick = js;
        quickPending = { js: js, t: Date.now() };
        settings.save();
    }
    Connections {
        target: settings
        function onThemeModeChanged() { quick.writeQuickSoon(); }
        function onSnapEnabledChanged() { quick.writeQuickSoon(); }
        function onEdgeEnabledChanged() { quick.writeQuickSoon(); }
        function onMagnetEnabledChanged() { quick.writeQuickSoon(); }
        function onKeysEnabledChanged() { quick.writeQuickSoon(); }
        function onSwapEnabledChanged() { quick.writeQuickSoon(); }
        function onTileEnabledChanged() { quick.writeQuickSoon(); }
        function onTileModeChanged() { quick.writeQuickSoon(); }
    }
}
