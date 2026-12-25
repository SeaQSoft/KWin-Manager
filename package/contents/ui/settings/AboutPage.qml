import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../code/constants.js" as C
import "../../code/i18n.js" as I

// Settings page: about
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: sv4
    PageTitle { page: "about"; title: I.tr("About") }

    // name, version and who made it
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: heroCol.implicitHeight + 40
        radius: 12
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0;
                    color: Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.22) }
            GradientStop { position: 1;
                    color: Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.06) }
        }
        border.width: 1
        border.color: Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.45)
        ColumnLayout {
            id: heroCol
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14
            RowLayout {
                spacing: 16
                Image { source: "../../icons/kwinmanager.png"; sourceSize: Qt.size(64, 64) }
                ColumnLayout {
                    spacing: 2
                    Label { text: C.APP_NAME; font.bold: true;
                            font.pointSize: Qt.application.font.pointSize + 9 }
                    Label { text: I.tr("Version") + " " + win.vm.version; color: win.ui.accent;
                            font.bold: true; font.pointSize: Qt.application.font.pointSize + 2 }
                    Label {
                        text: I.tr("Made by SeaQ. Not affiliated with KDE.")
                        opacity: 0.7
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
    Card {
        title: I.tr("How it works")
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: I.tr("Grab a window by its title bar and drag it up. The snap bar slides down; drop the window onto a zone and it fills exactly that area. Drag it away again and it gets its old size back.")
        }
    }
    Card {
        title: I.tr("Features")
        Repeater {
            model: [
                [I.tr("Screen edges"),
                        I.tr("Push a window against an edge or corner: maximize, halves, quarters.")],
                [I.tr("Window magnet"),
                        I.tr("Windows stick to each other and to the screen edges.")],
                [I.tr("Keyboard shortcuts"),
                        I.tr("Snap the active window with key combinations.")],
                [I.tr("Swap windows"),
                        I.tr("Two windows trade places: drop one onto the other, or by key.")],
                [I.tr("Automatic tiling"),
                        I.tr("Every window gets its place by itself, like in a tiling window manager.")],
                [I.tr("Modes"),
                        I.tr("Snapping and automatic tiling run as two modes – one shortcut switches between them.")]
            ]
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 2
                Label { text: modelData[0]; font.bold: true }
                Label { text: modelData[1]; Layout.fillWidth: true; wrapMode: Text.WordWrap;
                        opacity: 0.8 }
            }
        }
    }
    Card {
        title: I.tr("Support KWin Manager")
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.8
            text: I.tr("If you like KWin Manager, you can support its development – thank you!")
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            DonateButton {
                label: I.tr("Donate with PayPal")
                sub: "paypal.me/SeaQSoft"
                url: "https://paypal.me/SeaQSoft"
                fill: "#0070ba"
                glyph: "♥"
            }
            DonateButton {
                label: I.tr("Buy me a coffee")
                sub: "buymeacoffee.com/seaq"
                url: "https://buymeacoffee.com/seaq"
                fill: "#ffdd00"
                ink: "#1d1d1f"
                glyph: "☕"
            }
        }
    }
    Card {
        title: I.tr("Information")
        GridLayout {
            columns: 2
            columnSpacing: 16
            rowSpacing: 6
            Label { text: I.tr("Version"); opacity: 0.7 }
            Label { text: win.vm.version }
            Label { text: I.tr("Author"); opacity: 0.7 }
            Label { text: win.vm.author }
            Label { text: I.tr("License"); opacity: 0.7 }
            Label { text: "GPL-3.0-or-later" }
            Label { text: I.tr("Settings file"); opacity: 0.7 }
            Label { text: "~/.config/kwinmanager.ini" }
        }
    }
}
