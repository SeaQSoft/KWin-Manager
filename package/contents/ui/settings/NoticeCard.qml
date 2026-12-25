import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A hint with a warning stripe, e.g. when KDE's own helper does the same job.
// action: text of a button on the right (empty: no button), triggered() on click.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: nc
    property string text
    property string action
    signal triggered()
    Layout.fillWidth: true
    implicitHeight: ncRow.implicitHeight + 28
    radius: 10
    color: Qt.rgba(0.96, 0.6, 0.15, 0.12)
    border.width: 1
    border.color: Qt.rgba(0.96, 0.6, 0.15, 0.55)
    Rectangle { width: 4; radius: 2; anchors.left: parent.left; anchors.top: parent.top;
            anchors.bottom: parent.bottom; anchors.margins: 8; color: "#f39c1f" }
    RowLayout {
        id: ncRow
        anchors.left: parent.left; anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 22; anchors.rightMargin: 12
        spacing: 12
        Label {
            id: ncLabel
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: nc.text
        }
        Button {
            visible: nc.action !== ""
            text: nc.action
            onClicked: nc.triggered()
        }
    }
}
