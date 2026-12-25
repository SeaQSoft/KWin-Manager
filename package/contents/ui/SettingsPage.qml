import QtQuick
import QtQuick.Layouts
import "../code/i18n.js" as I
import "../code/keys.js" as K
import "settings"

// Content of the settings window. Colors come from the system palette
// (vm.ui); the snap bar's own colors (vm.pal) are only used in previews.
Item {
    id: win

    required property EditorModel vm
    // true:  frameless window, draws its own title bar and resize grips (the editor window)
    // false: content only, for a window that KWin decorates
    property bool framed: true
    readonly property var cfg: vm.settings
    readonly property var ui: vm.ui
    signal closeRequested()

    // same system colors for controls that use the Qt palette instead of Kirigami
    readonly property var sp: vm.sysPalette
    palette.window: sp.window
    palette.windowText: sp.windowText
    palette.base: sp.base
    palette.alternateBase: sp.alternateBase
    palette.text: sp.text
    palette.button: sp.button
    palette.buttonText: sp.buttonText
    palette.highlight: sp.highlight
    palette.highlightedText: sp.highlightedText
    palette.placeholderText: Qt.rgba(sp.text.r, sp.text.g, sp.text.b, 0.5)
    palette.toolTipBase: sp.toolTipBase
    palette.toolTipText: sp.toolTipText
    palette.brightText: sp.brightText
    palette.mid: sp.mid
    palette.light: sp.light
    palette.dark: sp.dark

    LayoutMirroring.enabled: I.isRtl()
    LayoutMirroring.childrenInherit: true

    readonly property var swatches: ["#0078d4", "#4cc2ff", "#0099bc", "#00b294", "#10893e",
            "#ffb900",
                                     "#f7630c", "#e81123", "#e3008c", "#c239b3", "#8764b8",
                                             "#7a7574"]

    Rectangle {
        anchors.fill: parent
        color: win.ui.window
        radius: win.framed ? 10 : 0
        border.width: win.framed ? 1 : 0
        border.color: win.ui.line
    }

    // switch to a page by the page itself (never by a fixed number)
    function openPage(page) { pages.currentIndex = page.StackLayout.index; }
    function openPageNamed(name) {
        const page = Array.from(pages.children).find((p) => p.objectName === name);
        if (page) openPage(page);
    }
    function openLayouts() { openPage(layoutsPage); }
    function openKeyboard() { openPage(keyboardPage); }
    // a shortcut to change right away (from another page)
    function changeKey(action) { openPage(keyboardPage); editingAction = action; }

    // pages, search, resetting (settings/PageTools.qml)
    PageTools { id: tools; win: win; pages: pages; toast: toast }
    readonly property var nav: tools.nav
    function pageIcon(p) { return tools.entry(p).i; }
    function pageTint(p) { return tools.entry(p).c; }
    function pageTitle(p) { return tools.entry(p).t; }
    function pageStatus(p) { return tools.status(p); }
    function register(row) { tools.register(row); }
    function unregister(row) { tools.unregister(row); }
    function search(q) { return tools.search(q); }
    function jump(res) { tools.jump(res); }
    function resetOne(key, label) { tools.resetOne(key, label); }
    function restoreKeys(keys) { tools.restoreKeys(keys); }
    Shortcut { sequences: [StandardKey.Find]; onActivated: sidebar.focusSearch() }


    // the keys that switch the mode (empty when none is set)
    function modeKeys() {
        return vm.shortcuts.keys["KWinManagerModeSwitch"] || [];
    }
    function setMode(tiling) {
        if (!vm.modesAvailable) return;
        cfg.tileMode = tiling;
    }

    // ------------------------------------------------------- keyboard logic
    property string editingAction: ""
    property var conflicts: []          // [{ action, code, owners }]

    Connections {
        target: win.vm.shortcuts
        function onConflict(action, code, owners) {
            const rest = win.conflicts.filter(function (c) { return !(c.action === action &&
                    c.code === code); });
            rest.push({ action: action, code: code, owners: owners });
            win.conflicts = rest;
        }
    }

    function assignKey(action, code) {
        win.conflicts = win.conflicts.filter(function (c) { return c.action !== action.id; });
        vm.shortcuts.assign(action.id, vm.commands.shortcutText(action), code);
        editingAction = "";
    }

    function applyScheme(scheme) {
        cfg.keyScheme = scheme.id;
        conflicts = [];
        // actions without a key in this scheme keep what they have,
        // "No shortcuts" clears everything
        vm.shortcuts.assignAll(schemeList(scheme, scheme.id === "none"));
    }
    function schemeList(scheme, all) {
        const list = [];
        for (let i = 0; i < K.ACTIONS.length; i++) {
            const a = K.ACTIONS[i], code = K.schemeKey(a, scheme);
            if (code || all)
                list.push({ action: a.id, text: vm.commands.shortcutText(a), code: code });
        }
        return list;
    }

    function takeOver(c) {
        conflicts = conflicts.filter(function (x) { return x !== c; });
        const a = K.actionById(c.action);
        vm.shortcuts.reassign(a.id, vm.commands.shortcutText(a), c.code, c.owners);
    }

    function currentScheme() {
        const i = K.SCHEMES.findIndex(function (x) { return x.id === cfg.keyScheme; });
        return K.SCHEMES[i >= 0 ? i : 0];
    }

    // back to the key of the chosen scheme (or no key, if the scheme has none)
    function resetKey(action) {
        assignKey(action, K.schemeKey(action, currentScheme()));
    }

    function resetAllKeys() {
        conflicts = [];
        editingAction = "";
        vm.shortcuts.assignAll(schemeList(currentScheme(), true));
    }

    function takeOverAll() {
        const list = conflicts.slice();
        for (let i = 0; i < list.length; i++) takeOver(list[i]);
    }

    function lum(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b; }

    // turns "MHIAX" into what the fallback title bar can offer: M (app icon), A, X
    function decoButtons(s) {
        const out = [];
        for (const ch of String(s || "")) if ("MAX".indexOf(ch) >= 0 &&
                out.indexOf(ch) < 0) out.push(ch);
        return out;
    }

    // ------------------------------------------------------------------ layout
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: win.framed ? 1 : 0
        spacing: 0

        // title bar of the frameless fallback: drag to move, double-click to maximize.
        // Height, button sizes, spacing, font and alignment come from the
        // active window decoration (see readMetrics in core/DecorationReader.qml).
        SettingsTitleBar { id: titleBar }
        Rectangle { Layout.fillWidth: true; height: 1; color: win.ui.line; visible: win.framed }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // ---------------------------------------------------------- sidebar
            Sidebar {
                id: sidebar
                current: pages.children[pages.currentIndex]?.objectName ?? ""
                onChosen: (name) => win.openPageNamed(name)
            }
            Rectangle { Layout.fillHeight: true; width: 1; color: win.ui.line }

            // ------------------------------------------------------------ pages
            StackLayout {
                id: pages
                objectName: "pages"
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: 0
                // each page has a name; the sidebar asks for pages by name only
                OverviewPage { objectName: "overview" }
                SnapBarPage { objectName: "snapbar" }
                ScreenEdgesPage { objectName: "edges" }
                WindowPickerPage { objectName: "picker" }
                AutomaticTilingPage { objectName: "tiling" }
                WindowMagnetPage { objectName: "magnet" }
                SwapWindowsPage { objectName: "swap" }
                KeyboardPage { id: keyboardPage; objectName: "shortcuts" }
                LayoutsPage { id: layoutsPage; objectName: "layouts" }
                GeneralPage { objectName: "general" }
                AboutPage { objectName: "about" }
            }
        }
    }

    // -------------------------------------------------------- window buttons
    function press(kind) {
        if (kind === "X") closeRequested();
        else if (kind === "A") vm.editor.toggleMaximize();
    }

    // a click anywhere brings the editor to the front (KWin does not do that
    // for its own windows); a PointHandler only watches, controls still work
    PointHandler { onActiveChanged: if (active) win.vm.editor.raiseEditor() }

    // all four edges and corners; the top edge sits above the title bar drag
    Grip { mode: 1; width: 8; anchors.right: parent.right; anchors.top: parent.top;
            anchors.bottom: parent.bottom; anchors.topMargin: 14; anchors.bottomMargin: 14;
            cursorShape: Qt.SizeHorCursor }
    Grip { mode: 4; width: 8; anchors.left: parent.left; anchors.top: parent.top;
            anchors.bottom: parent.bottom; anchors.topMargin: 14; anchors.bottomMargin: 14;
            cursorShape: Qt.SizeHorCursor }
    Grip { mode: 2; height: 8; anchors.left: parent.left; anchors.right: parent.right;
            anchors.bottom: parent.bottom; anchors.leftMargin: 14; anchors.rightMargin: 14;
            cursorShape: Qt.SizeVerCursor }
    Grip { mode: 8; height: 4; anchors.left: parent.left; anchors.right: parent.right;
            anchors.top: parent.top; anchors.leftMargin: 14; anchors.rightMargin: 14;
            cursorShape: Qt.SizeVerCursor }
    Grip { mode: 3; width: 14; height: 14; anchors.right: parent.right;
            anchors.bottom: parent.bottom; cursorShape: Qt.SizeFDiagCursor }
    Grip { mode: 6; width: 14; height: 14; anchors.left: parent.left; anchors.bottom: parent.bottom;
            cursorShape: Qt.SizeBDiagCursor }
    Grip { mode: 9; width: 14; height: 14; anchors.right: parent.right; anchors.top: parent.top;
            cursorShape: Qt.SizeBDiagCursor }
    Grip { mode: 12; width: 14; height: 14; anchors.left: parent.left; anchors.top: parent.top;
            cursorShape: Qt.SizeFDiagCursor }

    // ------------------------------------------------------- layout actions
    function editLayout(i) { layoutActs.edit(i); }
    function newLayout() { layoutActs.create(); }
    function saveEditor() { layoutActs.save(); }
    function duplicateLayout(i) { layoutActs.duplicate(i); }
    function askDelete(i) { layoutActs.askDelete(i); }
    function askReset() { layoutActs.askReset(); }
    LayoutActions { id: layoutActs; vm: win.vm; popup: editorPopup; confirm: confirm }

    LayoutEditorPopup { id: editorPopup }

    ConfirmDialog { id: confirm }
    Toast { id: toast }
}
