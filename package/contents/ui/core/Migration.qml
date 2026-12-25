import QtQuick
import QtCore
import org.kde.kwin
import "../../code/oldnames.js" as Old
import "../../code/debug.js" as D

// Once, after a rename: takes over the settings of the old script and switches
// it off, so the two never run side by side. Its keys: see KeyMigration.qml.
// The old names are kept in code/oldnames.js. Nothing is lost: the old
// settings file stays where it was.
QtObject {
    id: mig
    required property SettingsStore settings
    required property KwinConfig kwinrc
    // settings that belong to this copy only and are never taken over
    readonly property var skip: ["location", "category", "objectName", "migrateVersion",
        "oldKeysMoved", "oldKeys", "movedFrom", "movedNotice", "lastQuick", "lastOpenCount"]
    readonly property string none: "\u0001none"

    // 1) old ini -> new ini. Runs before anything reads the settings. Only the
    // newest old script that left something behind counts.
    function copySettings() {
        const cfg = settings;
        if (cfg.migrateVersion >= 1) return 0;
        let n = 0;
        for (let i = 0; i < Old.SCRIPTS.length && !cfg.movedFrom; i++) {
            const s = Old.SCRIPTS[i];
            n = copyFrom(s);
            if (n > 0 || kwinrc.readUser("Plugins/" + s.plugin + "Enabled", "") === "true")
                cfg.movedFrom = s.plugin;
            if (n > 0) D.info("Migration", "took over " + n + " settings from " + s.file);
        }
        cfg.movedNotice = n > 0;
        cfg.migrateVersion = 1;
        cfg.save();
        return n;
    }
    // number of settings taken over from the old script s
    function copyFrom(s) {
        const cfg = settings;
        let old = null, n = 0;
        try {
            // the location has to be there from the start: Settings reads it only once
            const loc = String(cfg.location).replace(/\/[^\/]*$/, "") + s.file;
            old = oldSettings.createObject(mig, { location: loc });
            for (const k in cfg) {
                if (skip.indexOf(k) >= 0 || /Changed$/.test(k)) continue;
                const cur = cfg[k], t = typeof cur;
                if (t !== "boolean" && t !== "number" && t !== "string") continue;
                const v = old.value(k, none);
                if (v === none || v === undefined || v === null) continue;
                cfg[k] = t === "boolean" ? (v === true || String(v) === "true") :
                        t === "number" ? (Number(v) || 0) : String(v);
                n++;
            }
        } catch (e) { D.error("Migration", "old settings not read", e); }
        if (old) old.destroy();
        return n;
    }

    // 2) old scripts off: they stay off in kwinrc and are stopped right now.
    // Only those switched on there - kwinrc is not touched otherwise.
    property PlasmaScript plasma: PlasmaScript {}
    // the old settings file (its location has to be known when it is made)
    property Component oldSettings: Component { Settings { category: "General" } }
    property DBusCall unload: DBusCall {
        service: "org.kde.KWin"
        path: "/Scripting"
        dbusInterface: "org.kde.kwin.Scripting"
        method: "unloadScript"
    }
    function switchOldOff() {
        kwinrc.sync();
        const on = Old.SCRIPTS.map(function (s) { return s.plugin; }).filter(function (p) {
            return kwinrc.readUser("Plugins/" + p + "Enabled", "") === "true";
        });
        if (!on.length) return;
        D.info("Migration", "switching off " + on.join(", "));
        const write = on.map(function (p) {
            return " c.writeEntry(" + JSON.stringify(p + "Enabled") + ", 'false');";
        });
        plasma.run("var c = ConfigFile('kwinrc'); c.group = 'Plugins';" + write.join(""));
        on.forEach(function (p) {
            try {
                unload.arguments = [String(p)];
                unload.call();
            } catch (e) { D.error("Migration", p + " not stopped", e); }
        });
    }
    // every start: an old script switched on again by hand goes off again
    function startup() {
        switchOldOff();
        if (settings.migrateVersion < 2) settings.migrateVersion = 2;
    }
}
