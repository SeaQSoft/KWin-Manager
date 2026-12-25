import QtQuick
import ".."

// A setting with a switch. With `key` it reads and writes that setting itself.
// Needs `win` (the SettingsPage) in its context.
SettingRow {
    id: swr
    property bool checked: key !== "" ? !!win.cfg[key] : false
    signal toggled(bool v)
    AccentSwitch {
        checked: swr.checked
        onToggled: { if (swr.key !== "") win.cfg[swr.key] = checked; swr.toggled(checked); }
    }
}
