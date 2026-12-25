import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../code/i18n.js" as I

// One setting: name and description on the left, the control on the right.
// key: the setting it changes - a reset button shows while it differs from the
// default. Every row can be found by the search (name, description, keywords).
// Needs `win` (the SettingsPage) in its context.
Item {
    id: row
    property string text
    property string desc: ""
    property string key: ""
    property string keywords: ""
    property bool indent: false
    property int lead: 0                  // room for something in front (a tile)
    property bool flashing: false
    readonly property bool isSettingRow: true
    default property alias control: holder.data
    Layout.fillWidth: true
    Layout.leftMargin: indent ? 18 : 0
    implicitHeight: Math.max(36, line.implicitHeight + 8)

    // the first visible item of the box draws no line above itself
    readonly property bool first: {
        const p = parent;
        if (!p) return true;
        for (let i = 0; i < p.children.length; i++) {
            const c = p.children[i];
            if (c === row) return true;
            if (c.visible && c.implicitHeight > 0) return false;
        }
        return true;
    }
    readonly property bool changed: key !== "" && (key in win.vm.defaults) &&
            win.cfg[key] !== win.vm.defaults[key]
    Rectangle {
        visible: !row.first
        x: 0; y: -3
        width: row.width; height: 1
        color: win.ui.line
    }
    Rectangle {                        // found by the search: lights up for a moment
        anchors.fill: parent
        anchors.margins: -4
        radius: 6
        color: win.ui.accent
        opacity: row.flashing ? 0.22 : 0
        Behavior on opacity { NumberAnimation { duration: row.flashing ? 120 : 1400 } }
    }
    Timer { running: row.flashing; interval: 450; onTriggered: row.flashing = false }
    RowLayout {
        id: line
        anchors.left: parent.left; anchors.right: parent.right
        anchors.leftMargin: row.lead
        anchors.verticalCenter: parent.verticalCenter
        spacing: 16
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            opacity: row.enabled ? 1 : 0.45
            Label { text: row.text; Layout.fillWidth: true; wrapMode: Text.WordWrap }
            Label {
                text: row.desc
                visible: row.desc !== ""
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.65
                font.pointSize: Math.max(7, Qt.application.font.pointSize - 1)
            }
        }
        ToolButton {
            visible: row.changed && row.enabled
            icon.name: "edit-undo"
            icon.color: win.ui.accent
            display: AbstractButton.IconOnly
            text: I.tr("Reset %1", row.text)
            ToolTip.visible: hovered; ToolTip.text: text
            onClicked: win.resetOne(row.key, row.text)
        }
        RowLayout { id: holder; spacing: 8 }
    }
    Component.onCompleted: win.register(row)
}
