import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I
import "../../code/keys.js" as K

// Settings page: keyboard
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    readonly property bool on: win.cfg.keysEnabled
    // the groups of actions as tabs
    readonly property var tabs: [
        { t: I.tr("Snap"), g: ["halves", "quarters", "thirds"] },
        { t: I.tr("Windows"), g: ["window", "switch"] },
        { t: I.tr("Tiling"), g: ["tiling"] },
        { t: I.tr("Features"), g: ["modes", "features"] }
    ]
    property int tab: 0
    function tabOf(id) {
        const a = K.actionById(id);
        return Math.max(0, tabs.findIndex((t) => a && t.g.indexOf(a.group) >= 0));
    }
    // the search found a key row: its tab first
    function revealRow(row) { if (row.action) tab = tabOf(row.action.id); }
    Connections {
        target: win
        function onEditingActionChanged() {
            if (win.editingAction !== "") page.tab = page.tabOf(win.editingAction);
        }
    }
    PageTitle {
        page: "shortcuts"; feature: "keysEnabled"
        title: I.tr("Shortcuts")
        subtitle: I.tr("Move and arrange windows with the keyboard.")
    }

    Card {
        enabled: page.on
        SettingRow {
            text: I.tr("Key scheme")
            desc: I.tr("Sets the keys of all actions at once. You can still change single keys below.")
            SafeCombo {
                id: schemeBox
                implicitWidth: 250
                textRole: "t"
                model: K.SCHEMES.map(function (s) { return { t: I.tr(s.text), id: s.id }; })
                currentIndex: Math.max(0,
                        K.SCHEMES.findIndex(function (s) { return s.id === win.cfg.keyScheme;
                        }))
            }
            AccentButton {
                text: I.tr("Apply")
                enabled: win.vm.shortcuts.available
                onClicked: win.applyScheme(K.SCHEMES[schemeBox.currentIndex])
            }
        }
        SettingRow {
            text: I.tr("Reset all keys")
            desc: I.tr("Gives every action the key of the chosen scheme again and removes keys the scheme does not have.")
            AccentButton {
                text: I.tr("Reset all")
                icon.name: "edit-undo"
                enabled: win.vm.shortcuts.available
                onClicked: win.resetAllKeys()
            }
        }
        Label {
            visible: !win.vm.shortcuts.available
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: win.ui.negative
            text: I.tr("KDE's shortcut service did not answer. You can still set the keys in System Settings → Shortcuts → KWin.")
        }
    }

    // keys that another program already uses
    Card {
        visible: win.conflicts.length > 0
        title: I.tr("Keys already in use")
        Repeater {
            model: win.conflicts
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: I.tr("%1 is used by “%2”.", K.toText(modelData.code),
                               modelData.owners.map(function (o) { return o.name + " (" +
                                       o.app + ")"; }).join(", ") || "?")
                          + " " + I.tr("Wanted for: %1",
                                  I.tr(K.actionById(modelData.action).text))
                }
                AccentButton {
                    text: I.tr("Take it over")
                    onClicked: win.takeOver(modelData)
                }
            }
        }
        RowLayout {
            Item { Layout.fillWidth: true }
            AccentButton { text: I.tr("Take over all"); visible: win.conflicts.length > 1;
                    onClicked: win.takeOverAll() }
            AccentButton { text: I.tr("Keep them"); onClicked: win.conflicts = [] }
        }
    }

    Segmented {
        objectName: "keyTabs"
        Layout.alignment: Qt.AlignHCenter
        options: page.tabs.map((t) => t.t)
        current: page.tab
        onPicked: (i) => { page.tab = i; win.editingAction = ""; }
    }
    Repeater {
        model: K.GROUPS.filter((g) => page.tabs[page.tab].g.indexOf(g.id) >= 0)
        delegate: Card {
            id: groupCard
            enabled: page.on
            required property var modelData
            title: I.tr(modelData.text)
            Repeater {
                model: K.ACTIONS.filter(function (a) {
                    return a.group === groupCard.modelData.id;
                })
                delegate: KeyRow { required property var modelData; action: modelData }
            }
        }
    }

    Card {
        title: I.tr("Good to know")
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: I.tr("The snapping actions use the same gaps as the snap bar and remember the size before snapping: “Restore the size before snapping” brings it back.")
        }
    }
}
