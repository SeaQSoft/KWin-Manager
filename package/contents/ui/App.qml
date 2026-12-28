import QtQuick
import QtCore
import QtQml.Models
import "core"
import "view"
import "../code/constants.js" as C
import "../code/debug.js" as D

// KWin Manager – Snap Smarter. Work Better.
// Drag a window towards the top edge, the snap bar slides down, drop the
// window on a zone and it gets resized into place. Around that: screen edges,
// a window magnet with sticky edges, swapping windows, keyboard shortcuts and
// automatic tiling. Snapping (bar + edges) and tiling get in each other's way,
// so they run as two modes; a shortcut switches between them.
Item {
    id: root
    objectName: "kwinmanager"

    // set from metadata.json by tools/sync_version.py (build.sh) - change it there
    readonly property string version: "2.6.0"
    readonly property string author: "SeaQ"

    // ------------------------------------------------------------------ modes
    // Mode 1: snap bar + screen edges (+ magnet, keys, swap).
    // Mode 2: automatic tiling (+ magnet for floating windows, keys, swap).
    // With tiling switched off there is only mode 1; with snap bar and screen
    // edges both off there is only mode 2.
    Modes { id: modesPart; settings: cfg }
    property alias modes: modesPart
    readonly property bool snapFeatures: modesPart.snapFeatures
    readonly property bool modesAvailable: modesPart.modesAvailable
    readonly property bool tilingMode: modesPart.tilingMode
    readonly property bool snapOn: modesPart.snapOn
    readonly property bool edgeOn: modesPart.edgeOn

    property alias settings: cfg
    property alias layoutModel: layoutsList
    property alias editorDialog: layoutsDialog
    property alias overlayDialog: overlay

    // ---------------------------------------------------------------- settings
    // Everything the editor changes lives in ~/.config/kwinmanager.ini.
    // kwinrc is read in one place (core/KwinConfig.qml). It is only written
    // through Plasma's scripting interface (quick menu values, see quick.js;
    // switching the old script off, see Migration.qml) - never by hand.

    SettingsStore { id: cfg }
    KwinConfig { id: kwinrcPart; configHome: root.configHome }
    property alias kwinrc: kwinrcPart

    ColorScheme { id: colors; settings: cfg }


    // ----------------------------------------------------------------- layouts
    ListModel { id: layoutsList }
    property alias barLayouts: barPart.barLayouts

    LayoutStore {
        id: layoutsPart
        settings: cfg
        layoutModel: layoutsList
        onChanged: { bar.rebuildBar(); tiler.refreshLayouts(); }
    }
    property alias layouts: layoutsPart

    SnapBarController {
        id: barPart
        settings: cfg; adapter: adapterPart; screen: screenPart; dragInfo: dragPart.info
        layoutModel: layoutsList; preview: previewPart; snapper: snapperPart
        onUpdateWanted: dragPart.updateDrag()
    }
    property alias bar: barPart

    DragMachine {
        id: dragPart
        settings: cfg; adapter: adapterPart; modes: modesPart; screen: screenPart
        snaps: snapsPart; magnet: magnetPart; bar: barPart; edges: edgesPart
        swap: swapPart; tiling: tiler; picker: pickerPart
    }
    PickerController {
        id: pickerPart
        settings: cfg; adapter: adapterPart; modes: modesPart; snapper: snapperPart
        snaps: snapsPart
    }
    property alias drag: dragPart
    property alias demoMode: barPart.demoMode
    // ------------------------------------------------- base: screen, snaps
    ScreenState { id: screenPart; adapter: adapterPart }
    property alias screen: screenPart
    property alias curOutput: screenPart.curOutput
    property alias scrGeo: screenPart.scrGeo
    property alias areaGeo: screenPart.areaGeo
    property alias virtGeo: screenPart.virtGeo
    readonly property rect overlayGeo: screenPart.overlayGeo
    SnapMemory { id: snapsPart }
    property alias snaps: snapsPart
    Snapper { id: snapperPart; adapter: adapterPart; snaps: snapsPart; holder: dragPart.holder }
    PreviewState { id: previewPart }
    property alias preview: previewPart
    property alias previewRect: previewPart.rect
    property alias previewVisible: previewPart.visible
    SwapController {
        id: swapPart
        settings: cfg; adapter: adapterPart; snaps: snapsPart; modes: modesPart
        dragInfo: dragPart.info; holder: dragPart.holder
        preview: previewPart; magnet: magnetPart; tiling: tiler; motion: glidePart
    }
    property alias swap: swapPart

    EdgeController {
        id: edgesPart
        settings: cfg; adapter: adapterPart; screen: screenPart; modes: modesPart
        dragInfo: dragPart.info; preview: previewPart; snapper: snapperPart
    }
    property alias edges: edgesPart
    MagnetController {
        id: magnetPart
        settings: cfg; adapter: adapterPart; snaps: snapsPart
        dragInfo: dragPart.info; holder: dragPart.holder
    }
    property alias magnet: magnetPart

    // ---------------------------------------------------------------- geometry
    function refreshVirtual() { screenPart.refreshVirtual(); }
    function refreshScreen(out) { screenPart.refreshScreen(out); }

    KWinAdapter {
        id: adapterPart
        snaps: snapsPart
        editorTitle: layoutsDialog.title
    }
    property alias adapter: adapterPart

    // every part cleans up after itself (Component.onDestruction in each)

    function showOsd(text) {
        refreshScreen(adapter.outputAt(adapter.cursor()));
        osd.show(text, areaGeo);
    }

    EditorWindow {
        id: editorPart
        dialog: layoutsDialog; adapter: adapterPart; screen: screenPart
        shortcuts: shortcutService; deco: decoPart; commands: commandsPart
    }
    property alias editor: editorPart

    // ~/.config (KDE's config files; kwinrc is read in KwinConfig.qml)
    readonly property string configHome:
            String(StandardPaths.writableLocation(StandardPaths.GenericConfigLocation))
            .replace(/^file:\/\//, "")
    DecorationReader {
        id: decoPart
        kwinrc: kwinrcPart
        configHome: root.configHome
        dataHome: root.dataHome
        onDecorationRead: kdePart.readKdeOptions()
    }
    property alias deco: decoPart

    // ---------------------------------------------- KDE's own drag helpers
    // KWin can maximize/tile windows at screen edges and snap them by itself.
    // The editor points that out, because both then react to the same drag.
    KdeOptions {
        id: kdePart
        settings: cfg
        kwinrc: kwinrcPart
        snapOn: root.snapOn
        edgeOn: root.edgeOn
        tilingMode: root.tilingMode
    }
    property alias kde: kdePart

    readonly property string dataHome:
            String(StandardPaths.writableLocation(StandardPaths.GenericDataLocation))
            .replace(/^file:\/\//, "")

    QuickSettingsSync {
        id: quickPart
        settings: cfg; kwinrc: kwinrcPart; shortcuts: shortcutService
        commands: commandsPart; keyMigration: keyMigratePart
        onMessage: (text) => root.showOsd(text)
    }
    property alias quick: quickPart

    Migration {
        id: migratePart
        settings: cfg; kwinrc: kwinrcPart
    }
    property alias migration: migratePart
    KeyMigration {
        id: keyMigratePart
        settings: cfg; shortcuts: shortcutService; commands: commandsPart
    }
    property alias keyMigration: keyMigratePart

    CommandRouter {
        id: commandsPart
        settings: cfg; adapter: adapterPart; modes: modesPart; snaps: snapsPart
        tiling: tiler; swap: swapPart; bar: barPart; snapper: snapperPart; drag: dragPart
        picker: pickerPart
        onMessage: (text) => root.showOsd(text)
    }
    property alias commands: commandsPart

    property alias shortcuts: shortcutService
    ShortcutService { id: shortcutService }

    property alias tiling: tiler
    GlideLink { id: glidePart; settings: cfg }
    Tiler {
        id: tiler
        motion: glidePart
        settings: cfg; adapter: adapterPart; snaps: snapsPart; modes: modesPart
        dragInfo: dragPart.info; layoutModel: layoutsList
        onMessage: (text) => root.showOsd(text)
        onFloatedByHand: (w) => {
            screenPart.follow();
            floatAsk.askFor(w, tiler.floatSet, screenPart.areaGeo);
        }
    }

    // window classes of the open windows (for "Always floating")

    onTilingModeChanged: {
        drag.modeChanged();
        bar.resetHover();
        quick.writeQuickSoon();
    }

    Component.onCompleted: {
        D.setVerbose(cfg.debugLog);
        D.started(root.version);
        migratePart.copySettings();
        migratePart.startup();
        layouts.loadLayouts();
        refreshVirtual();
        refreshScreen(adapter.activeScreen());
        const list = adapter.stacking();
        for (let i = 0; i < list.length; i++) drag.hooks.hookWindow(list[i]);
        if (quick.pollQuick()) openTimer.start();
        kde.applyKdeOverrides();
        kwinrcWatch.start();
        quick.writeQuickSoon();
        quick.startMigration();
    }

    // The quick menu is looked at every few seconds (it is only changed by
    // hand). The window decoration is read when the editor opens.
    property int kwinrcPollMs: C.KWINRC_POLL_MS
    Timer {
        id: kwinrcWatch
        interval: root.kwinrcPollMs
        repeat: true
        onTriggered: if (quick.pollQuick()) editor.openSettings()
    }

    Timer {                       // give KWin a moment after startup
        id: openTimer
        interval: C.STARTUP_SETTLE_MS
        onTriggered: editor.openSettings()
    }

    // ----------------------------------------------------------------- overlay
    // Click-through layer above everything, on the screen in use (moves along with the cursor).
    OverlayWindow {
        id: overlay
        bar: barPart; preview: previewPart; screen: screenPart; settings: cfg; modes: modesPart
        colors: colors
    }

    WindowPicker { picker: pickerPart; colors: colors }
    Osd { id: osd; colors: colors }
    FloatAsk { id: floatAsk; colors: colors; onAlways: (cls) => tiler.alwaysFloat(cls) }
    property alias floatAsk: floatAsk

    // what the settings editor may see and do
    EditorModel {
        id: editorModel
        settings: cfg; colors: colors; modes: modesPart; screen: screenPart; deco: decoPart
        kde: kdePart; layoutModel: layoutsList; layouts: layoutsPart; editor: editorPart
        shortcuts: shortcutService; commands: commandsPart; bar: barPart; tiling: tiler
        glide: glidePart
        version: root.version; author: root.author
    }
    EditorDialog { id: layoutsDialog; vm: editorModel }
}
