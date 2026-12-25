import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A row of choices, one of them picked (like a segmented button).
// strong: the picked one is filled with the accent color.
// Needs `win` (the SettingsPage) in its context.
Control {
    id: seg
    property var options: []
    property int current: 0
    property bool strong: false
    signal picked(int index)
    hoverEnabled: true
    implicitHeight: 32
    implicitWidth: segRow.implicitWidth + 4
    opacity: enabled ? 1 : 0.5
    background: Rectangle { radius: 8
            color: Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b, 0.09) }
    contentItem: RowLayout {
        id: segRow
        spacing: 2
        Repeater {
            model: seg.options
            delegate: AbstractButton {
                id: opt
                required property string modelData
                required property int index
                readonly property bool on: index === seg.current
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 2
                implicitWidth: lab.implicitWidth + 26
                onClicked: if (!on) seg.picked(index)
                Accessible.role: Accessible.RadioButton
                Accessible.checked: on
                contentItem: Label {
                    id: lab
                    text: opt.modelData
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.bold: opt.on
                    color: opt.on && seg.strong ? win.ui.accentText : win.ui.text
                }
                background: Rectangle {
                    radius: 6
                    visible: opt.on
                    color: seg.strong ? win.ui.accent : (win.ui.dark ?
                            Qt.lighter(win.ui.window, 1.6) : "white")
                }
            }
        }
    }
}
