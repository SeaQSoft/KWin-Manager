import QtQuick
import QtQml.Models
import "core"
import "../code/defaults.js" as Defaults

// Everything the settings editor (SettingsPage and the pages in settings/)
// may see and do - and nothing more. The pages reach it as `win.vm`.
QtObject {
    required property SettingsStore settings
    required property ColorScheme colors
    required property Modes modes
    required property ScreenState screen
    required property DecorationReader deco
    required property KdeOptions kde
    required property ListModel layoutModel
    required property LayoutStore layouts
    required property EditorWindow editor
    required property ShortcutService shortcuts
    required property CommandRouter commands
    required property SnapBarController bar
    required property Tiler tiling
    required property GlideLink glide
    property string version: ""
    property string author: ""

    // colors: the snap bar's (pal) and the editor's (ui, system palette)
    readonly property QtObject pal: colors.bar
    readonly property QtObject ui: colors.ui
    readonly property var sysPalette: colors.system
    readonly property bool modesAvailable: modes.modesAvailable
    readonly property bool tilingMode: modes.tilingMode
    readonly property real screenAspect: screen.aspect
    readonly property var barLayouts: bar.barLayouts
    // KDE's own drag helpers (the pages point them out)
    readonly property bool kdeMaximizeTop: kde.kdeMaximizeTop
    readonly property bool kdeQuickTile: kde.kdeQuickTile
    readonly property int kdeWindowSnap: kde.kdeWindowSnap
    readonly property int kdeBorderSnap: kde.kdeBorderSnap
    // the settings each "Recommended values" button resets
    readonly property var groupGeneral: Defaults.groupGeneral
    readonly property var groupAppearance: Defaults.groupAppearance
    readonly property var groupEdges: Defaults.groupEdges
    readonly property var groupMagnet: Defaults.groupMagnet
    readonly property var groupTiling: Defaults.groupTiling
    readonly property var groupSwap: Defaults.groupSwap
    readonly property var groupBehavior: Defaults.groupBehavior
    readonly property var groupPicker: Defaults.groupPicker
    readonly property var defaults: Defaults.values

    function resetGroup(keys) { settings.reset(keys); }
    function openAppClasses() { return tiling.adapter.appClasses(); }
}
