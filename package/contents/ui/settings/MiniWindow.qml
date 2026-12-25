import QtQuick

// A tiny window with a title bar.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    property real shade: 0.92
    radius: 4
    color: Qt.rgba(1, 1, 1, shade)
    Rectangle { width: parent.width; height: 12; radius: 4; color: Qt.rgba(0, 0, 0, 0.45)
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 4;
                color: parent.color } }
}
