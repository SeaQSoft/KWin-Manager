import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A group of settings: its title above, the rows in a rounded box with a line
// between two rows, an optional note below.
// Needs `win` (the SettingsPage) in its context.
ColumnLayout {
    id: card
    property string title: ""
    property string foot: ""
    readonly property bool isCard: true
    default property alias content: col.data
    Layout.fillWidth: true
    spacing: 7
    Label {
        visible: card.title !== ""
        text: card.title
        font.bold: true
        Layout.leftMargin: 2
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: col.implicitHeight + 12
        radius: 10
        color: win.ui.card
        border.width: 1
        border.color: win.ui.line
        ColumnLayout {
            id: col
            x: 14; y: 6
            width: parent.width - 28
            spacing: 6
        }
    }
    Label {
        visible: card.foot !== ""
        text: card.foot
        Layout.fillWidth: true
        Layout.leftMargin: 2
        wrapMode: Text.WordWrap
        opacity: 0.65
        font.pointSize: Math.max(7, Qt.application.font.pointSize - 1)
    }
}
