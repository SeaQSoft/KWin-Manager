import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// One of the two modes as a card to pick: a small picture, its name, a line
// about it. The running one has the accent frame and the filled dot.
// Needs `win` (the SettingsPage) in its context.
AbstractButton {
    id: mc
    property bool tiling: false
    property string title
    property string about
    property var boxes: []              // [x, y, w, h, opacity] in percent of the picture
    readonly property bool on: win.vm.tilingMode === tiling
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: mcCol.implicitHeight + 24
    implicitWidth: 200
    enabled: on || win.vm.modesAvailable
    opacity: enabled ? 1 : 0.55
    hoverEnabled: true
    padding: 12
    onClicked: win.setMode(tiling)
    Accessible.role: Accessible.RadioButton
    Accessible.checked: on
    background: Rectangle {
        radius: 12
        color: win.ui.card
        border.width: 2
        border.color: mc.on ? win.ui.accent : (mc.hovered ? Qt.rgba(win.ui.text.r, win.ui.text.g,
                win.ui.text.b, 0.25) : win.ui.line)
    }
    contentItem: ColumnLayout {
        id: mcCol
        spacing: 6
        Rectangle {
            id: pic
            Layout.fillWidth: true
            implicitHeight: 104
            radius: 8
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.darker(win.ui.accent, 2.4) }
                GradientStop { position: 1; color: Qt.darker(win.ui.accent, 1.5) }
            }
            Repeater {
                model: mc.boxes
                delegate: Rectangle {
                    required property var modelData
                    x: pic.width * modelData[0] / 100; y: pic.height * modelData[1] / 100
                    width: pic.width * modelData[2] / 100; height: pic.height * modelData[3] / 100
                    radius: 4
                    color: "white"
                    opacity: 0.88 * (modelData[4] || 1)
                }
            }
        }
        RowLayout {
            Layout.topMargin: 5
            Layout.fillWidth: true
            Label { text: mc.title; font.bold: true; Layout.fillWidth: true
                    font.pointSize: Qt.application.font.pointSize + 1 }
            Rectangle {
                width: 18; height: 18; radius: 9
                color: mc.on ? win.ui.accent : "transparent"
                border.width: mc.on ? 0 : 1.5
                border.color: Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b, 0.35)
                ThemeIconLoader { anchors.centerIn: parent; visible: mc.on; name: "dialog-ok-apply"
                        size: 12; mask: true; color: win.ui.accentText }
            }
        }
        Label { text: mc.about; opacity: 0.65; wrapMode: Text.WordWrap; Layout.fillWidth: true }
    }
}
