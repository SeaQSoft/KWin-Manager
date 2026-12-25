import QtQuick
import QtQuick.Controls

// A row that leads to another page (with what it shows there on the right).
// Needs `win` (the SettingsPage) in its context.
SettingRow {
    id: lr
    property string target
    property string value: ""
    signal activated()
    Label { text: lr.value; visible: lr.value !== ""; opacity: 0.65 }
    ThemeIconLoader { name: "go-next"; size: 14; opacity: 0.6 }
    MouseArea {
        parent: lr
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { lr.activated(); if (lr.target !== "") win.openPageNamed(lr.target); }
    }
}
