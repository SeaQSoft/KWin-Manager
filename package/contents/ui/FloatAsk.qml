import QtQuick
import "core"
import "../code/constants.js" as C
import QtQuick.Controls
import org.kde.plasma.core as PlasmaCore
import "../code/i18n.js" as I

// A window was taken out of the automatic tiling by hand: a small question at
// the bottom of the screen – only this time, or always for this app? Without
// an answer it goes away after a few seconds (= only this time).
PlasmaCore.Dialog {
    id: dlg
    title: C.ASK_TITLE     // our own window: never snapped or tiled
    property ColorScheme colors          // the editor's colors (ui)
    property string appClass: ""     // the application ("dolphin")
    property string appName: ""      // as shown ("Dolphin")
    signal always(string appClass)   // "Always for this app" was chosen
    location: PlasmaCore.Types.Floating
    type: PlasmaCore.Dialog.OnScreenDisplay
    backgroundHints: PlasmaCore.Types.NoBackground
    flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
    visible: false

    readonly property var ui: colors ? colors.ui : null

    // taken out of the tiling by hand: ask whether that should hold for its app
    // (not when the app floats always anyway)
    function askFor(w, floatSet, area) {
        const cls = String(w.resourceClass || "").toLowerCase();
        if (!cls || floatSet[cls]) return;
        ask(cls, String(w.caption || cls).split(" – ").pop(), area);
    }
    function ask(cls, name, area) {
        appClass = cls; appName = name || cls;
        x = Math.round(area.x + (area.width - box.width) / 2);
        y = Math.round(area.y + area.height * 0.82);
        visible = true;
        hideTimer.restart();
    }
    function close() { hideTimer.stop(); visible = false; }

    Item {
        id: box
        width: Math.max(360, row.implicitWidth + 32)
        height: 96
        Timer { id: hideTimer; interval: 8000; onTriggered: dlg.close() }
        Rectangle {
            anchors.fill: parent
            radius: 12
            color: dlg.ui ? Qt.rgba(dlg.ui.window.r, dlg.ui.window.g, dlg.ui.window.b, 0.96) :
                    "#202020"
            border.width: 1
            border.color: dlg.ui ? dlg.ui.line : "#40ffffff"
        }
        Text {
            id: label
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 14
            text: I.tr("%1 floats now.", dlg.appName)
            color: dlg.ui ? dlg.ui.text : "white"
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }
        Row {
            id: row
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            spacing: 10
            Button { objectName: "onlyNow"; text: I.tr("Only this time"); onClicked: dlg.close() }
            Button {
                objectName: "always"
                text: I.tr("Always for this app")
                highlighted: true
                onClicked: { dlg.always(dlg.appClass); dlg.close(); }
            }
        }
    }
}
