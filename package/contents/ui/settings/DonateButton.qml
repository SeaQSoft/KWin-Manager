import QtQuick
import QtQuick.Layouts

// Support buttons in the colors of the services (PayPal blue, coffee yellow).
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: db
    property string label
    property string sub
    property string url
    property color fill
    property color ink: "white"
    property string glyph: ""
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 62
    radius: 12
    color: dbMa.pressed ? Qt.darker(fill, 1.15) :
            (dbMa.containsMouse ? Qt.lighter(fill, 1.08) : fill)
    scale: dbMa.pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Behavior on color { ColorAnimation { duration: 90 } }
    Row {
        anchors.centerIn: parent
        spacing: 12
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: db.glyph
            font.pixelSize: 24
            color: db.ink
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text { text: db.label; color: db.ink; font.pixelSize: 15; font.weight: Font.Bold }
            Text { text: db.sub; color: db.ink; opacity: 0.75; font.pixelSize: 11 }
        }
    }
    MouseArea {
        id: dbMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Qt.openUrlExternally(db.url)
    }
    Accessible.role: Accessible.Link
    Accessible.name: db.label
}
