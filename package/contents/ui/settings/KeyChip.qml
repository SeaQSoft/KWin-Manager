import QtQuick
import QtQuick.Controls
import "../../code/keys.js" as K

// "Ctrl+Alt+Left" drawn as key caps
// Needs `win` (the SettingsPage) in its context.
Row {
    id: kc
    property int code: 0
    spacing: 3
    Repeater {
        model: K.toText(kc.code).split("+").filter(function (p) { return p !== ""; })
        delegate: Rectangle {
            required property string modelData
            implicitWidth: Math.max(22, capLabel.implicitWidth + 12)
            implicitHeight: capLabel.implicitHeight + 6
            radius: 4
            color: win.ui.card
            border.width: 1
            border.color: Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b, 0.3)
            Rectangle { anchors.left: parent.left; anchors.right: parent.right;
                    anchors.bottom: parent.bottom; height: 2; radius: 2;
                    color: Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b, 0.18) }
            Label { id: capLabel; anchors.centerIn: parent; text: parent.modelData;
                    font.pointSize: Math.max(7, Qt.application.font.pointSize - 1) }
        }
    }
}
