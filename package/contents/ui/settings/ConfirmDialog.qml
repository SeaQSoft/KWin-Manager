import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Yes/no question (delete a layout, reset all layouts).
// Needs `win` (the SettingsPage) in its context.
Item {
    id: confirm
    property string title: ""
    property string message: ""
    property var action: null
    anchors.fill: parent
    anchors.topMargin: win.framed ? win.vm.deco.titleBarHeight + 1 : 0
    visible: false
    z: 60
    function ask(t, m, a) { title = t; message = m; action = a; visible = true; }

    Shade {}
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 420)
        height: cCol.implicitHeight + 40
        radius: 12
        color: win.ui.window
        border.width: 1
        border.color: win.ui.line
        ColumnLayout {
            id: cCol
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12
            Label { text: confirm.title; font.bold: true;
                    font.pointSize: Qt.application.font.pointSize + 2 }
            Label { text: confirm.message; wrapMode: Text.WordWrap; Layout.fillWidth: true;
                    opacity: 0.8 }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                AccentButton { text: I.tr("Cancel"); onClicked: confirm.visible = false }
                AccentButton {
                    text: I.tr("Yes"); highlighted: true
                    onClicked: { confirm.visible = false; if (confirm.action) confirm.action(); }
                }
            }
        }
    }
}
