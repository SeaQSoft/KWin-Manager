import QtQuick
import QtQuick.Layouts

// A small monitor used by the illustrations. Children go onto its screen.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: mon
    default property alias content: screenArea.data
    property real screenW: Math.min(width - 48, (height - 54) * 16 / 10)
    property real screenH: screenW * 10 / 16
    property alias screen: screenArea
    Layout.fillWidth: true
    implicitHeight: 250
    radius: 10
    color: Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b, 0.04)
    border.width: 1
    border.color: win.ui.line
    Rectangle {          // bezel
        id: bezel
        width: mon.screenW + 14; height: mon.screenH + 14
        anchors.horizontalCenter: parent.horizontalCenter
        y: 14
        radius: 9
        color: "#1b1e23"
        border.width: 1; border.color: "#3a3f47"
        Rectangle {      // screen
            id: screenArea
            x: 7; y: 7; width: mon.screenW; height: mon.screenH
            radius: 4
            clip: true
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.darker(win.ui.accent, 2.6) }
                GradientStop { position: 1.0; color: Qt.darker(win.ui.accent, 1.7) }
            }
        }
    }
    Rectangle {          // neck
        width: 26; height: 12
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: bezel.bottom
        color: "#2a2e35"
    }
    Rectangle {          // foot
        width: 96; height: 6; radius: 3
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: bezel.bottom; anchors.topMargin: 12
        color: "#2a2e35"
    }
}
