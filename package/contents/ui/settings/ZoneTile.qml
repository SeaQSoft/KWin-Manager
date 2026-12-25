import QtQuick
import QtQuick.Controls

// One zone on the monitor drawing.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: zt
    property string label
    property bool on: true
    radius: 5
    color: on ? Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.32) :
            Qt.rgba(1, 1, 1, 0.03)
    border.width: 1
    border.color: on ? Qt.lighter(win.ui.accent, 1.5) : Qt.rgba(1, 1, 1, 0.18)
    Label {
        anchors.centerIn: parent
        width: parent.width - 8
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        text: zt.label
        color: "white"
        opacity: zt.on ? 0.95 : 0.35
        font.bold: true
        font.pointSize: Math.max(7, Qt.application.font.pointSize - 1)
    }
}
