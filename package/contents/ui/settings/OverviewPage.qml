import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I
import "../../code/oldnames.js" as Old

// Settings page: overview - the mode, and every feature with its state.
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    PageTitle {
        page: "overview"
        title: I.tr("Overview")
        subtitle: I.tr("Choose how your windows are arranged.")
    }
    // after moving over from a script with an old name, until the editor is closed
    NoticeCard {
        visible: win.cfg.movedNotice
        text: I.tr("%1 was replaced by KWin Manager. Your settings were taken over.",
                Old.byPlugin(win.cfg.movedFrom)?.name ?? "")
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 7
        Label { text: I.tr("Mode"); font.bold: true; Layout.leftMargin: 2 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ModeCard {
                objectName: "modeSnapping"
                tiling: false
                title: I.tr("Snapping")
                about: I.tr("You place windows. They snap into position.")
                boxes: [[34, 6, 32, 13, 0.55], [5, 26, 43, 66], [52, 26, 43, 66, 0.35]]
            }
            ModeCard {
                objectName: "modeTiling"
                tiling: true
                title: I.tr("Tiling")
                about: I.tr("Windows arrange themselves.")
                boxes: [[4, 7, 52, 86], [59, 7, 37, 41, 0.75], [59, 52, 37, 41, 0.55]]
            }
        }
        Label {
            visible: !win.vm.modesAvailable
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.65
            text: !win.cfg.tileEnabled ? I.tr("Tiling is off. Turn it on to use both modes.")
                : I.tr("Snap Bar and Screen Edges are off. Turn one on to use both modes.")
        }
    }
    Card {
        SettingRow {
            text: I.tr("Switch mode")
            keywords: "shortcut key"
            Repeater {
                model: win.modeKeys()
                delegate: KeyChip { required property var modelData; code: modelData }
            }
            Label { visible: win.modeKeys().length === 0; text: I.tr("None"); opacity: 0.6 }
            AccentButton { text: I.tr("Change…")
                    onClicked: win.changeKey("KWinManagerModeSwitch") }
        }
    }
    Card {
        title: I.tr("Features")
        foot: I.tr("Turn a feature on or off at the top of its page.")
        Repeater {
            model: [
                { p: "snapbar", d: I.tr("Drag a window to the top and pick a spot.") },
                { p: "edges", d: I.tr("Push a window to an edge or corner.") },
                { p: "picker", d: I.tr("After a snap, fill the free room with your other windows.") },
                { p: "tiling", d: I.tr("Windows arrange themselves.") },
                { p: "magnet", d: I.tr("Windows stick to each other and to the screen.") },
                { p: "swap", d: I.tr("Two windows trade places.") },
                { p: "shortcuts", d: I.tr("Move and arrange windows with the keyboard.") }
            ]
            delegate: FeatureRow {
                required property var modelData
                page: modelData.p
                text: win.pageTitle(modelData.p)
                desc: modelData.d
            }
        }
    }
}
