import QtQuick

// ----------------------------------------------------------- resize grips
// Needs `win` (the SettingsPage) in its context.
MouseArea {
    property int mode: 0     // 1 width, 2 height, 3 both
    z: 40
    visible: win.framed && !win.vm.editor.dlgMaximized
    hoverEnabled: true
    onPressed: win.vm.editor.beginWindowDrag()
    onPositionChanged: if (pressed) win.vm.editor.resizeWindow(mode)
    onReleased: win.vm.editor.endWindowDrag()
}
