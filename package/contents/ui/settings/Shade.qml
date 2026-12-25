import QtQuick

// --------------------------------------------- overlays inside the window No Qt Popups here:
// inside a KWin-created window they end up misplaced or cut off at the window border.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    anchors.fill: parent
    color: Qt.rgba(0, 0, 0, 0.45)
    radius: win.framed ? 10 : 0
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons;
            onWheel: (w) => w.accepted = true }
}
