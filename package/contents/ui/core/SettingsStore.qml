import QtQuick
import QtCore
import "../../code/debug.js" as D
import "../../code/defaults.js" as Def

// All settings of the editor: ~/.config/kwinmanager.ini.
// The default values live in code/defaults.js only (also used by
// "Recommended values"); here are just the names and types.
// App.qml creates it as `SettingsStore { id: cfg }`.
Settings {
    id: cfg
    location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) +
            "/kwinmanager.ini"
    category: "General"

    property bool snapEnabled: Def.values.snapEnabled
    property bool showPreview: Def.values.showPreview
    property bool restoreSize: Def.values.restoreSize
    property int windowGap: Def.values.windowGap
    property int edgeMargin: Def.values.edgeMargin

    property int themeMode: Def.values.themeMode            // 0 system, 1 light, 2 dark
    property bool useSystemAccent: Def.values.useSystemAccent
    property string customAccent: Def.values.customAccent
    property int barOpacity: Def.values.barOpacity
    property int barScale: Def.values.barScale
    property int thumbWidth: Def.values.thumbWidth
    property int cornerRadius: Def.values.cornerRadius
    property int perRow: Def.values.perRow
    property bool showLayoutName: Def.values.showLayoutName

    property int triggerDistance: Def.values.triggerDistance
    property bool twoStage: Def.values.twoStage
    property int peekDistance: Def.values.peekDistance
    property int activationWidth: Def.values.activationWidth
    property int showDelay: Def.values.showDelay
    property int hideDelay: Def.values.hideDelay
    property int hideMargin: Def.values.hideMargin
    property int slideDistance: Def.values.slideDistance
    property int slideInDuration: Def.values.slideInDuration
    property int slideOutDuration: Def.values.slideOutDuration
    property int easingStyle: Def.values.easingStyle
    property bool fadeEnabled: Def.values.fadeEnabled

    property bool editorSnapping: Def.values.editorSnapping
    // previews in the accent color, or neutral
    property bool previewAccent: Def.values.previewAccent

    // screen edges: push a window against an edge or corner
    property bool edgeEnabled: Def.values.edgeEnabled
    property bool edgeSmart: Def.values.edgeSmart
    property bool edgePreview: Def.values.edgePreview
    property int edgeDistance: Def.values.edgeDistance
    property int edgeCornerSize: Def.values.edgeCornerSize      // percent of the screen side
    property int edgeDelay: Def.values.edgeDelay

    // window magnet: edges stick to other windows and the screen edge
    property bool magnetEnabled: Def.values.magnetEnabled
    property int magnetDistance: Def.values.magnetDistance
    property bool magnetWindows: Def.values.magnetWindows
    property bool magnetScreen: Def.values.magnetScreen
    property bool magnetResize: Def.values.magnetResize
    property bool magnetGap: Def.values.magnetGap
    // px a window has to be pushed into another one
    property int magnetResist: Def.values.magnetResist
    // also snap into a screen corner (both borders)
    property bool magnetCorners: Def.values.magnetCorners
    property bool stickyEnabled: Def.values.stickyEnabled    // touching windows resize together
    // stacked windows keep their edges in line
    property bool stickyAligned: Def.values.stickyAligned
    property bool stickyShake: Def.values.stickyShake      // shake the mouse to let them go
    // linked resizing through KWin's own tiles: fully in sync
    property bool stickySync: Def.values.stickySync
    property bool stickyDim: Def.values.stickyDim        // fade the windows that do not follow
    // held longer at an edge: grow up to the next window
    property bool edgeFill: Def.values.edgeFill
    property int edgeFillDelay: Def.values.edgeFillDelay
    // KDE's own edge tiling is paused while this script runs
    property bool kdeEdgesOff: Def.values.kdeEdgesOff
    // KDE's own snap zones are paused while the magnet is on
    property bool kdeSnapOff: Def.values.kdeSnapOff

    property bool keysEnabled: Def.values.keysEnabled
    property string keyScheme: Def.values.keyScheme   // last scheme applied in the editor
    property int tuneVersion: Def.values.tuneVersion            // see QuickSettingsSync.migrateTune
    property int keysVersion: Def.values.keysVersion            // 2: mode key moved to Ctrl+Alt+A
    property int migrateVersion: 0         // 1: old ini taken over, 2: old script off
    // moving over from a script with an old name (Migration, KeyMigration)
    property string movedFrom: ""          // its plugin id, "" = nothing to take over
    property bool movedNotice: false       // the editor still has to tell about it, once
    property string oldKeys: ""            // its keys, written down until all are moved
    property bool oldKeysMoved: false

    // automatic tiling
    property bool tileEnabled: Def.values.tileEnabled
    property string tileLayout: Def.values.tileLayout     // see tiling.js LAYOUTS
    // percent of the width for the main window
    property int tileRatio: Def.values.tileRatio
    property int tileMasters: Def.values.tileMasters
    // new windows: 0 at the end, 1 main place, 2 after the active one
    property int tileInsert: Def.values.tileInsert
    property bool tileFlip: Def.values.tileFlip          // main area on the right
    // a single window: percent of the width, centered
    property int tileSingleWidth: Def.values.tileSingleWidth
    // a single window ignores the outer margin
    property bool tileSingleNoGap: Def.values.tileSingleNoGap
    property bool tileRulesOn: Def.values.tileRulesOn       // layout by number of windows
    property string tileRules: Def.values.tileRules
    property bool tileAnimate: Def.values.tileAnimate        // windows glide to their place
    property int tileAnimMs: Def.values.tileAnimMs
    property int motionCurve: Def.values.motionCurve       // code/ease.js: 0 smooth … 5 linear
    // window classes KWin Manager Glide never animates, comma separated
    property string glideExclude: Def.values.glideExclude
    property bool tileKwinTiles: Def.values.tileKwinTiles     // use KWin's own tiles (experimental)
    property string kwinTilesSaved: ""     // the user's own KWin tile layouts while ours are in
    // window classes that never take part, comma separated
    property string tileFloatApps: Def.values.tileFloatApps

    // swapping windows
    property bool swapEnabled: Def.values.swapEnabled
    // drop a window on another one to trade places
    property bool swapDrag: Def.values.swapDrag
    // show where the window goes while dragging
    property bool swapPreview: Def.values.swapPreview
    property bool swapAnimate: Def.values.swapAnimate
    // mode 1: own overlap needed before a swap
    property bool swapOwnDepth: Def.values.swapOwnDepth
    property int swapDepth: Def.values.swapDepth             // ... in percent of the smaller window
    // mode 1: held over the other window this long, it is laid on top instead
    property bool swapHoldOff: Def.values.swapHoldOff
    property int swapHoldMs: Def.values.swapHoldMs
    // Window Picker: the other windows fill the room left after a snap
    // after maximizing: off, or the picker on a fixed side (0 right, 1 left, 2 bottom)
    property bool pickerMax: Def.values.pickerMax
    property int pickerMaxSide: Def.values.pickerMaxSide
    property bool pickerEnabled: Def.values.pickerEnabled
    property bool pickerKeys: Def.values.pickerKeys             // also after snapping by key
    // more details in the journal - no UI: debugLog=true in the ini (see ARCHITECTURE.md)
    property bool debugLog: false
    onDebugLogChanged: D.setVerbose(debugLog)
    Component.onCompleted: D.setVerbose(debugLog)

    property bool tileMode: false          // mode 2 (tiling) is the active one
    // quick settings: last values seen in kwinrc (see pollQuick)
    property int lastOpenCount: -1
    property string lastQuick: ""

    property string layoutsJson: ""
    // ---------------------------------------------------------- functions
    function save() { try { cfg.sync(); } catch (e) { D.error("settings", "not saved", e); } }
    // the default values back for these keys ("Recommended values")
    function reset(keys) {
        for (let i = 0; i < keys.length; i++) cfg[keys[i]] = Def.values[keys[i]];
        save();
    }
}
