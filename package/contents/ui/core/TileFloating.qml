import QtQuick
import ".."

// Windows that do not take part in the tiling: the apps the user always wants
// floating (setting tileFloatApps, as a set) and windows taken out by hand.
// `tiler` is Tiler.qml.
QtObject {
    required property Tiler tiler

    readonly property var floatSet: {
        const set = {};
        String(tiler.cfg.tileFloatApps || "").toLowerCase().split(/[,\s]+/)
                .forEach(function (s) { if (s) set[s] = true; });
        return set;
    }
    // taken out by the user (key, drop on an edge or the snap bar)
    function floatByHand(w) {
        if (tiler.floating[tiler.key(w)]) return;
        tiler.setFloating(w, true);
        tiler.floatedByHand(w);
    }
    // "always floating" for the app class cls
    function alwaysFloat(cls) {
        const c = String(cls || "").toLowerCase();
        if (!c || floatSet[c]) return;
        tiler.cfg.tileFloatApps = Object.keys(floatSet).concat([c]).join(", ");
        tiler.save();
    }
}
