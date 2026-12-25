import QtQuick
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// "Restore Defaults" for the settings of one page; Undo in the message below.
// Needs `win` (the SettingsPage) in its context.
RowLayout {
    id: rb
    property var keys: []
    Layout.fillWidth: true
    Item { Layout.fillWidth: true }
    AccentButton {
        objectName: "restoreDefaults"
        text: I.tr("Restore Defaults")
        icon.name: "edit-undo"
        enabled: rb.keys.some((k) => win.cfg[k] !== win.vm.defaults[k])
        onClicked: win.restoreKeys(rb.keys)
    }
}
