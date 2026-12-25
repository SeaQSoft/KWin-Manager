import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../code/i18n.js" as I

// A short message at the bottom ("… reset") with Undo, gone after six seconds.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: toast
    objectName: "toast"
    property string message: ""
    property var undo: null
    function show(text, undoFn) { message = text; undo = undoFn; visible = true; life.restart(); }
    visible: false
    z: 40
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 18
    width: tr.implicitWidth + 24
    height: tr.implicitHeight + 12
    radius: 10
    color: win.ui.text
    RowLayout {
        id: tr
        anchors.centerIn: parent
        spacing: 12
        Label { text: toast.message; color: win.ui.window }
        AbstractButton {
            objectName: "toastUndo"
            implicitWidth: ul.implicitWidth + 12; implicitHeight: ul.implicitHeight + 8
            contentItem: Label { id: ul; text: I.tr("Undo"); color: win.ui.window;
                    font.bold: true; font.underline: true; horizontalAlignment: Text.AlignHCenter }
            onClicked: { toast.visible = false; if (toast.undo) toast.undo(); }
        }
    }
    Timer { id: life; interval: 6000; onTriggered: toast.visible = false }
}
