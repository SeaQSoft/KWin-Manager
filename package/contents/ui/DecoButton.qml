import QtQuick
import "../code/debug.js" as D
import QtQuick.Controls
import "../code/i18n.js" as I

// Title bar button for the frameless fallback editor window (normally KWin
// draws the real decoration). It tries to look like your decoration's button:
//   1. Aurorae themes (SVG based decorations): the theme's
//      own button artwork is drawn, see AuroraeGlyph.qml
//   2. anything else (Breeze, Klassy, ...): icons from your icon theme
// Each step sits in its own Loader, so a missing QML module only drops us to
// the next fallback instead of breaking the whole window.
Item {
    id: btn

    property string kind: "X"          // M app icon, I minimize, A maximize, X close
    property var vm
    signal activated()

    readonly property string tip: kind === "M" ? "" : kind === "X" ? I.tr("Close") : kind === "I" ?
            I.tr("Minimize")
                                 : (vm.editor.dlgMaximized ? I.tr("Restore") : I.tr("Maximize"))

    readonly property string auroraeFile: kind === "X" ? "close" : kind === "I" ? "minimize" :
            (vm.editor.dlgMaximized ? "restore" : "maximize")
    readonly property string iconName: kind === "X" ? "window-close" : kind === "I" ?
            "window-minimize"
                                     : (vm.editor.dlgMaximized ? "window-restore" :
                                             "window-maximize")

    readonly property bool useAurorae: kind !== "M" && vm.deco.auroraeName !== "" &&
            aurorae.status === Loader.Ready && aurorae.item && aurorae.item.ok

    // same size the decoration gives its own buttons
    width: kind === "X" ? vm.deco.decoCloseW :
            (kind === "A" ? vm.deco.decoMaxW : vm.deco.decoButtonH)
    height: vm.deco.decoButtonH

    // menu button: the decoration shows the window icon there
    Image {
        visible: btn.kind === "M"
        anchors.centerIn: parent
        source: visible ? "../icons/kwinmanager.png" : ""
        sourceSize: Qt.size(Math.round(btn.height * 0.8), Math.round(btn.height * 0.8))
    }

    Loader {
        id: aurorae
        anchors.fill: parent
        active: btn.kind !== "M" && btn.vm.deco.auroraeName !== ""
        source: "AuroraeGlyph.qml"
        visible: btn.useAurorae
        onStatusChanged: if (status === Loader.Error) D.error("deco", "could not load the Aurorae button renderer (org.kde.ksvg missing?)", null)
        onLoaded: {
            item.themeName = Qt.binding(() => btn.vm.deco.auroraeName);
            item.file = Qt.binding(() => btn.auroraeFile);
            item.hovered = Qt.binding(() => ma.containsMouse);
            item.pressed = Qt.binding(() => ma.pressed);
        }
    }

    // icon-theme fallback with a round hover highlight, close turns red
    Rectangle {
        visible: btn.kind !== "M" && !btn.useAurorae
        anchors.centerIn: parent
        width: Math.min(btn.width, btn.height); height: width
        radius: width / 2
        color: ma.containsMouse ?
                (btn.kind === "X" ? "#da4453" :
                Qt.rgba(btn.vm.ui.text.r, btn.vm.ui.text.g, btn.vm.ui.text.b, 0.15))
                                : "transparent"
        Loader {
            id: icon
            anchors.centerIn: parent
            source: "ThemeIcon.qml"
            onLoaded: {
                item.name = Qt.binding(() => btn.iconName);
                item.width = Qt.binding(() => Math.round(btn.height * 0.6));
                item.height = Qt.binding(() => Math.round(btn.height * 0.6));
            }
        }
        Label {
            // last resort if no icon component could be loaded
            anchors.centerIn: parent
            visible: icon.status !== Loader.Ready
            text: btn.kind === "X" ? "✕" : btn.kind === "I" ? "–" : "▢"
            color: btn.vm.ui.text
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        onClicked: if (btn.kind !== "M") btn.activated()
        // same as a real window
        onDoubleClicked: if (btn.kind === "M") btn.vm.editor.closeSettings()
    }

    ToolTip.visible: ma.containsMouse && tip !== ""
    ToolTip.delay: 700
    ToolTip.text: tip
}
