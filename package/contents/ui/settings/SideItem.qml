import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../code/i18n.js" as I

// Sidebar entry: tile, name, "Off" / "Paused" - or a search result with the
// place it was found below. Not an ItemDelegate on purpose: Qt treats "&" in
// a delegate's text as a keyboard mnemonic.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: si
    property string text
    property string sub: ""
    property string page
    property bool current: false
    readonly property string state2: sub === "" ? win.pageStatus(page) : ""
    signal clicked()
    Layout.fillWidth: true
    implicitHeight: Math.max(33, col.implicitHeight + 10)
    radius: 7
    color: current ? win.ui.accent
                   : (siMouse.containsMouse ?
                           Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b,
                           0.07) : "transparent")
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 10
        Tile { size: 22; iconName: win.pageIcon(si.page); color: win.pageTint(si.page)
                opacity: si.state2 !== "" && !si.current ? 0.55 : 1 }
        ColumnLayout {
            id: col
            Layout.fillWidth: true
            spacing: 0
            Label {
                Layout.fillWidth: true
                text: si.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: si.current ? win.ui.accentText : win.ui.text
                opacity: si.state2 !== "" && !si.current ? 0.65 : 1
            }
            Label {
                visible: si.sub !== ""
                Layout.fillWidth: true
                text: si.sub
                elide: Text.ElideRight
                color: si.current ? win.ui.accentText : win.ui.text
                opacity: 0.65
                font.pointSize: Math.max(7, Qt.application.font.pointSize - 1.5)
            }
        }
        Label {
            visible: si.state2 !== ""
            text: si.state2 === "off" ? I.tr("Off") : I.tr("Paused")
            color: si.current ? win.ui.accentText : win.ui.text
            opacity: 0.6
            font.pointSize: Math.max(7, Qt.application.font.pointSize - 1.5)
        }
    }
    MouseArea { id: siMouse; anchors.fill: parent; hoverEnabled: true; onClicked: si.clicked() }
}
