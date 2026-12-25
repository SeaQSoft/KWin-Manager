import QtQuick
import ".."
import "../../code/keys.js" as K
import "../../code/oldnames.js" as Old
import "../../code/debug.js" as D

// Once, after a rename: the keys of the old script's actions go to the new
// ones, all of them, and the old actions are unregistered.
//   1. every old key is read and written down (settings.oldKeys) - nothing
//      has changed yet, and an interrupted move goes on from there
//   2. per action: who else has the key? A stranger's key is left alone.
//      Old action cleared, new one set, read back. If that fails the old
//      action gets its keys back; again next start.
QtObject {
    id: km
    required property SettingsStore settings
    required property ShortcutService shortcuts      // the queue to kglobalaccel
    required property CommandRouter commands

    // `after` runs once everything is really done - not earlier
    function moveKeys(after) {
        const cfg = settings, script = Old.byPlugin(cfg.movedFrom);
        if (cfg.oldKeysMoved || !script) { after(); return; }
        const saved = savedKeys();
        if (saved) { applyAll(script, saved, after); return; }
        readAll(script, function (all) {
            if (!all) { after(); return; }             // kglobalaccel not there: next start
            cfg.oldKeys = JSON.stringify(all);
            cfg.save();
            applyAll(script, all, after);
        });
    }
    function savedKeys() {
        if (!settings.oldKeys) return null;
        try { return JSON.parse(settings.oldKeys); }
        catch (e) { D.error("Migration", "old keys not readable, read again", e); }
        return null;
    }

    // ------------------------------------------------------------- 1. read
    // { action id: [key codes] }, null if one could not be read
    function readAll(script, then) {
        const all = {};
        let left = K.ACTIONS.length, failed = false;
        K.ACTIONS.forEach(function (a) {
            shortcuts.enqueue({ method: "shortcut", id: oldAction(a, script),
                    cb: function (ok, reply) {
                if (ok) all[a.id] = shortcuts.codesOf(reply);
                else failed = true;
                if (--left === 0) then(failed ? null : all);
            } });
        });
    }
    function oldAction(a, script) {
        return shortcuts.actionIdFor(Old.oldActionId(a.id, script), commands.shortcutText(a));
    }

    // ------------------------------------------------------------- 2. move
    function applyAll(script, all, after) {
        const list = K.ACTIONS.filter(function (a) { return all[a.id] !== undefined; });
        let left = list.length, failed = false;
        const finish = function () {
            settings.oldKeys = failed ? JSON.stringify(all) : "";
            settings.oldKeysMoved = !failed;
            settings.save();
            if (failed) D.error("Migration", "old shortcuts not all moved, again next start", null);
            after();
        };
        if (!left) { finish(); return; }
        list.forEach(function (a) {
            moveKey(a, script, all[a.id], function (ok) {
                if (ok) delete all[a.id]; else failed = true;
                if (--left === 0) finish();
            });
        });
    }
    function moveKey(a, script, codes, done) {
        const drop = function () {
            shortcuts.enqueue({ method: "unregister", a: shortcuts.component,
                    b: Old.oldActionId(a.id, script), cb: function () { done(true); } });
        };
        if (!codes.length) {
            // an action the old script did not have yet keeps its default key
            if (script.allKeys) setNew(a, [], function (ok) { if (ok) drop(); else done(false); });
            else drop();
            return;
        }
        freeOnly(a, codes, function (ok, free) {
            if (!ok) { done(false); return; }                  // nothing touched yet
            const old = oldAction(a, script);
            shortcuts.enqueue({ method: "setForeignShortcut", id: old, keys: [],
                    cb: function (cleared) {
                if (!cleared) { done(false); return; }
                setNew(a, free, function (given) {
                    if (given) { drop(); return; }
                    setNew(a, [], function () {
                        shortcuts.enqueue({ method: "setForeignShortcut", id: old, keys: codes,
                                cb: function () { done(false); } });
                    });
                });
            } });
        });
    }
    // the codes no stranger uses: a key is never taken away from someone else
    function freeOnly(a, codes, then) {
        const free = [];
        let left = codes.length, allOk = true;
        codes.forEach(function (code) {
            shortcuts.ownersOf(a.id, code, function (ok, owners) {
                const others = owners.filter(function (o) {
                    return o.id[0] !== shortcuts.component || !Old.isOurs(o.id[1]);
                });
                if (!ok) allOk = false;
                else if (!others.length) free.push(code);
                else D.error("Migration", a.id + ": the old key " + K.toText(code) +
                        " belongs to " + others[0].name + " - set another one on the " +
                        "Keyboard page", null);
                if (--left === 0) then(allOk, free);
            });
        });
    }
    // sets the keys and reads them back
    function setNew(a, codes, then) {
        const id = shortcuts.actionIdFor(a.id, commands.shortcutText(a));
        shortcuts.enqueue({ method: "setForeignShortcut", id: id, keys: codes,
                cb: function (set) {
            if (!set) { then(false); return; }
            shortcuts.enqueue({ method: "shortcut", id: id, cb: function (ok, reply) {
                const now = ok ? shortcuts.codesOf(reply) : [];
                if (ok) shortcuts.setKeys(a.id, now);
                then(ok && now.length === codes.length &&
                        codes.every(function (c) { return now.indexOf(c) >= 0; }));
            } });
        } });
    }
}
