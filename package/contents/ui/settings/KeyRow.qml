import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I
import "../../code/keys.js" as K

// One action on the Keyboard page: current keys, and when opened the usual alternatives plus a
// builder for any other combination.
// Needs `win` (the SettingsPage) in its context.
ColumnLayout {
    id: kr
    property var action
    readonly property bool editing: win.editingAction === action.id
    readonly property var codes: win.vm.shortcuts.keys[action.id] || []
    // the key this action gets from the chosen scheme
    readonly property int schemeCode: K.schemeKey(action, win.currentScheme())
    readonly property bool isDefault: kr.codes.length === (kr.schemeCode ? 1 : 0)
                                      && (kr.schemeCode === 0 || kr.codes[0] === kr.schemeCode)
    property int mods: 0
    // for the search (like a SettingRow)
    readonly property string text: I.tr(action.text)
    readonly property string desc: ""
    readonly property string keywords: "key shortcut " + codes.map(K.toText).join(" ")
    property bool flashing: false
    SequentialAnimation on opacity {
        running: kr.flashing
        loops: 2
        NumberAnimation { to: 0.35; duration: 220 }
        NumberAnimation { to: 1; duration: 320 }
        onFinished: kr.flashing = false
    }
    Component.onCompleted: win.register(kr)
    Component.onDestruction: win.unregister(kr)
    Layout.fillWidth: true
    spacing: 8
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Label { text: I.tr(kr.action.text); Layout.fillWidth: true; wrapMode: Text.WordWrap }
        Repeater { model: kr.codes;
                delegate: KeyChip { required property int modelData; code: modelData } }
        Label { visible: kr.codes.length === 0; text: I.tr("None"); opacity: 0.5 }
        ToolButton {
            icon.name: "edit-undo"
            display: AbstractButton.IconOnly
            text: I.tr("Reset to default")
            ToolTip.visible: hovered; ToolTip.text: text
            // keeps its space so the rows stay aligned
            opacity: kr.isDefault ? 0 : 1
            enabled: !kr.isDefault && win.vm.shortcuts.available
            onClicked: win.resetKey(kr.action)
        }
        ToolButton {
            icon.name: kr.editing ? "dialog-close" : "document-edit"
            display: AbstractButton.IconOnly
            text: kr.editing ? I.tr("Close") : I.tr("Change")
            ToolTip.visible: hovered; ToolTip.text: text
            enabled: win.vm.shortcuts.available
            onClicked: {
                win.editingAction = kr.editing ? "" : kr.action.id;
                const c = kr.codes.length ? kr.codes[0] : K.defaultKey(kr.action);
                kr.mods = c ? K.modifiers(c) : (K.CTRL | K.ALT);
                keyBox.currentIndex = Math.max(0,
                        K.KEYS.findIndex(function (k) { return k[1] === K.baseKey(c); }));
            }
        }
    }
    Rectangle {
        visible: kr.editing
        Layout.fillWidth: true
        Layout.bottomMargin: 4
        implicitHeight: edCol.implicitHeight + 32
        radius: 10
        color: Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.07)
        border.width: 1
        border.color: Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.45)
        ColumnLayout {
            id: edCol
            // everything wraps inside the panel, nothing may stick out
            x: 16; y: 16
            width: parent.width - 32
            spacing: 8
            Label { text: I.tr("Usual combinations"); font.bold: true; opacity: 0.8 }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: K.suggestions(kr.action)
                    delegate: AccentButton {
                        required property int modelData
                        text: K.toText(modelData)
                        highlighted: kr.codes.indexOf(modelData) >= 0
                        onClicked: win.assignKey(kr.action, modelData)
                    }
                }
            }
            Label { text: I.tr("Your own combination"); font.bold: true; opacity: 0.8;
                    Layout.topMargin: 6 }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [["Meta", K.META], ["Ctrl", K.CTRL], ["Alt", K.ALT], ["Shift", K.SHIFT]]
                    delegate: AccentButton {
                        required property var modelData
                        text: modelData[0]
                        checkable: true
                        checked: (kr.mods & modelData[1]) !== 0
                        onToggled: kr.mods = checked ? (kr.mods | modelData[1]) :
                                (kr.mods & ~modelData[1])
                    }
                }
                Label { text: "+"; height: keyBox.height; verticalAlignment: Text.AlignVCenter;
                        leftPadding: 2; rightPadding: 2 }
                SafeCombo {
                    id: keyBox
                    width: 130
                    model: K.KEYS.map(function (k) { return k[0]; })
                }
                AccentButton {
                    text: I.tr("Set")
                    icon.name: "dialog-ok-apply"
                    highlighted: true
                    enabled: kr.mods !== 0 || K.KEYS[keyBox.currentIndex][0].indexOf("F") === 0
                    onClicked: win.assignKey(kr.action, kr.mods | K.KEYS[keyBox.currentIndex][1])
                }
            }
            Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; height: 1; color: win.ui.line }
            Flow {
                Layout.fillWidth: true
                layoutDirection: I.isRtl() ? Qt.LeftToRight : Qt.RightToLeft
                spacing: 6
                AccentButton {
                    text: I.tr("Close")
                    icon.name: "dialog-close"
                    onClicked: win.editingAction = ""
                }
                AccentButton {
                    text: I.tr("Remove")
                    icon.name: "edit-clear"
                    enabled: kr.codes.length > 0
                    onClicked: win.assignKey(kr.action, 0)
                }
                AccentButton {
                    text: I.tr("Reset to default")
                    icon.name: "edit-undo"
                    enabled: !kr.isDefault
                    onClicked: win.resetKey(kr.action)
                }
            }
        }
    }
    Rectangle { Layout.fillWidth: true; height: 1; color: win.ui.line; opacity: 0.6 }
}
