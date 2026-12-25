import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Popup to edit or create a snap layout (name + zone editor).
// Needs `win` (the SettingsPage) in its context.
Item {
    id: editorPopup
    property alias nameInput: nameField
    property alias layoutEditor: editor
    property int editIndex: -1
    property bool isNew: false
    property string originalName: ""
    anchors.fill: parent
    anchors.topMargin: win.framed ? win.vm.deco.titleBarHeight + 1 : 0
    visible: false
    z: 50
    function open() { visible = true; }
    function close() { visible = false; }

    Shade {}
    Rectangle {
        anchors.fill: parent
        anchors.margins: 18
        radius: 14
        color: win.ui.window
        border.width: 1
        border.color: win.ui.line

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                Label {
                    text: editorPopup.isNew ? I.tr("New layout") : I.tr("Edit layout")
                    font.bold: true
                    font.pointSize: Qt.application.font.pointSize + 4
                }
                Item { Layout.fillWidth: true }
                Label { text: I.tr("Name:") }
                TextField {
                    id: nameField
                    Layout.preferredWidth: 240
                    readOnly: true          // typed in a popup: see TextEntryPopup.qml
                    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor
                            onClicked: nameEntry.openOver(nameField, nameField.text) }
                }
                TextEntryPopup { id: nameEntry; onEdited: (t) => nameField.text = t }
            }
            LayoutEditor {
                id: editor
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 120
                snapping: win.cfg.editorSnapping
                aspect: win.vm.screenAspect
                accent: win.ui.accent
                accentText: win.ui.accentText
                zoneColor: win.ui.zone
                fg: win.ui.text
                lineColor: win.ui.line
                stageColor: win.ui.card
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                CheckBox {
                    text: I.tr("Snap dividers (¼, ⅓, ½ …)")
                    checked: win.cfg.editorSnapping
                    onToggled: win.cfg.editorSnapping = checked
                }
                Item { Layout.fillWidth: true }
                AccentButton { text: I.tr("Cancel"); onClicked: editorPopup.close() }
                AccentButton { text: I.tr("Save"); highlighted: true; icon.name: "document-save";
                        onClicked: win.saveEditor() }
            }
        }
    }
}
