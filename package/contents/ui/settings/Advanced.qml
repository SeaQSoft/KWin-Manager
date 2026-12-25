import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../code/i18n.js" as I

// "Advanced": rarely needed settings, folded away until clicked.
// Needs `win` (the SettingsPage) in its context.
ColumnLayout {
    id: adv
    property string summary: ""
    property string label: I.tr("Advanced")
    property bool open: false
    readonly property bool isAdvanced: true
    default property alias content: body.data
    Layout.fillWidth: true
    spacing: 12
    AbstractButton {
        id: head
        objectName: "advancedToggle"
        Layout.fillWidth: true
        implicitHeight: 28
        onClicked: adv.open = !adv.open
        contentItem: RowLayout {
            spacing: 6
            ThemeIconLoader { name: "go-next"; size: 14; rotation: adv.open ? 90 : 0 }
            Label { text: adv.label; font.bold: true }
            Label { text: adv.summary; opacity: 0.6; elide: Text.ElideRight;
                    Layout.fillWidth: true }
        }
        background: Rectangle {
            radius: 6
            color: head.hovered ? Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b, 0.06)
                    : "transparent"
        }
    }
    ColumnLayout {
        id: body
        visible: adv.open
        Layout.fillWidth: true
        spacing: 20
    }
}
