import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../code/i18n.js" as I

// Settings page: Window Picker (the other windows fill the room left after a snap)
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    readonly property bool on: win.cfg.pickerEnabled
    PageTitle {
        page: "picker"; feature: "pickerEnabled"; side: "snap"
        title: I.tr("Window Picker")
        subtitle: I.tr("After a snap the free room shows your other windows. Click one to fill the room, or drag it into a corner to fill only a part.")
    }
    Card {
        enabled: page.on
        SwitchRow {
            text: I.tr("Show after keyboard snapping"); key: "pickerKeys"
            desc: I.tr("Also when a window is snapped with a keyboard shortcut.")
        }
        SwitchRow {
            text: I.tr("Show after maximizing"); key: "pickerMax"
            desc: I.tr("The picker takes one half. A window chosen there puts the maximized one into the other half.")
        }
        SettingRow {
            text: I.tr("Side"); key: "pickerMaxSide"; indent: true
            enabled: win.cfg.pickerMax
            Segmented {
                options: [I.tr("Right"), I.tr("Left"), I.tr("Bottom")]
                current: win.cfg.pickerMaxSide
                onPicked: (i) => win.cfg.pickerMaxSide = i
            }
        }
    }
    Card {
        title: I.tr("How it works")
        Label {
            Layout.fillWidth: true
            Layout.topMargin: 4; Layout.bottomMargin: 4
            wrapMode: Text.WordWrap
            text: I.tr("Click a window: it fills the free room. Drag it to the upper or lower part (left or right in a wide room): it fills that half, down to an eighth of the screen. One window left fills the rest by itself; with more, the picker shows up again. Arrow keys choose, Enter places, Esc closes. The X closes a window the normal way.")
        }
    }
    RestoreButton { keys: win.vm.groupPicker }
}
