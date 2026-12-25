import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// The editor's own title bar: icon, title, window buttons (frameless window only).
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: titleBar
    visible: win.framed
    Layout.fillWidth: true
    Layout.preferredHeight: win.vm.deco.titleBarHeight
    color: win.ui.sidebar
    radius: 10
    Rectangle {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 10; color: parent.color
    }

    MouseArea {
        anchors.fill: parent
        onPressed: win.vm.editor.beginWindowDrag()
        onPositionChanged: if (pressed) win.vm.editor.moveWindow()
        onReleased: win.vm.editor.endWindowDrag()
        onDoubleClicked: win.vm.editor.toggleMaximize()
    }

    Row {
        id: leftButtons
        x: win.vm.deco.decoEdgeLeft
        y: win.vm.deco.decoButtonTop
        spacing: win.vm.deco.decoSpacing
        Repeater {
            model: win.decoButtons(win.vm.deco.buttonsLeft)
            DecoButton {
                required property string modelData
                kind: modelData; vm: win.vm
                onActivated: win.press(kind)
            }
        }
    }

    Label {
        readonly property real leftEdge: leftButtons.x + leftButtons.width +
                win.vm.deco.titleGapLeft
        readonly property real rightEdge: titleBar.width - rightButtons.x +
                win.vm.deco.titleGapRight
        // centered titles use the full width, like KWin does
        readonly property real side: Math.max(leftEdge, rightEdge)
        anchors.fill: parent
        leftPadding: win.vm.deco.titleAlign === "center" ? side : leftEdge
        rightPadding: win.vm.deco.titleAlign === "center" ? side : rightEdge
        text: I.tr("KWin Manager – Settings editor")
        font: win.vm.deco.titleFont
        // the theme's title color, unless it would be unreadable on our background
        readonly property real lumDiff:
                Math.abs(win.lum(win.vm.deco.titleColor) - win.lum(titleBar.color))
        color: win.vm.deco.titleColor.a > 0 && lumDiff > 0.4 ? win.vm.deco.titleColor :
                win.ui.text
        horizontalAlignment: win.vm.deco.titleAlign === "center" ? Text.AlignHCenter
                           : (win.vm.deco.titleAlign === "right" ? Text.AlignRight :
                                   Text.AlignLeft)
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    Row {
        id: rightButtons
        x: titleBar.width - width - win.vm.deco.decoEdgeRight
        y: win.vm.deco.decoButtonTop
        spacing: win.vm.deco.decoSpacing
        Repeater {
            model: win.decoButtons(win.vm.deco.buttonsRight)
            DecoButton {
                required property string modelData
                kind: modelData; vm: win.vm
                onActivated: win.press(kind)
            }
        }
    }
}
