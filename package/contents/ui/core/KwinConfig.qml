import QtQuick
import QtCore
import "../../code/debug.js" as D

// The one place that reads kwinrc. KWin reads it as a cascade, like every
// KConfig file:
//   ~/.config/kwinrc              what the user changed
//   ~/.config/kdedefaults/kwinrc  written by the active Global Theme
//   /etc/xdg/kwinrc               distribution defaults
// Nothing is ever written here: the quick menu values go through Plasma's
// scripting interface (quick.js), never into the file by hand.
// Keys are "Group/Key"; keys of an INI [General] group have no prefix.
// `configHome` is ~/.config (without file://).
QtObject {
    id: kc
    required property string configHome

    readonly property string missing: "\u0001missing"
    property Settings user: Settings { location: "file://" + kc.configHome + "/kwinrc" }
    property Settings themed: Settings {
        location: "file://" + kc.configHome + "/kdedefaults/kwinrc" }
    property Settings system: Settings { location: "file:///etc/xdg/kwinrc" }
    readonly property var layers: [user, themed, system]

    // read the files again (they may have changed on disk)
    function sync() {
        layers.forEach(function (s) {
            try { s.sync(); } catch (e) { D.error("kwinrc", "not read", e); }
        });
    }
    // only the user's own kwinrc (cheap: QSettings re-reads it only when the
    // file changed) - enough for the quick menu
    function syncUser() { try { user.sync(); } catch (e) { D.error("kwinrc", "not read", e); } }
    // the value that wins in the cascade, as text, or fallback
    function read(key, fallback) { return readFrom(layers, key, fallback); }
    // only what the user's own kwinrc says (the quick menu lives there)
    function readUser(key, fallback) { return readFrom([user], key, fallback); }

    // generic layered reader for any set of Settings objects (also used for
    // kdeglobals and the Aurorae theme files)
    function readFrom(list, key, fallback) {
        for (let i = 0; i < list.length; i++) {
            let v = missing;
            try { v = list[i].value(key, missing); } catch (e) { v = missing; }
            if (v === undefined || v === null) continue;
            if (Array.isArray(v)) v = v.join(",");
            if (String(v) !== missing) return String(v);
        }
        return fallback;
    }
}
