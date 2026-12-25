import QtQuick
import QtQuick.Controls
import "../../code/i18n.js" as I

// A feature on the overview: tile, name, what it does, On / Off / Paused - a
// click opens its page.
// Needs `win` (the SettingsPage) in its context.
SettingRow {
    id: fr
    property string page                // objectName of the page (never a number)
    readonly property string st: win.pageStatus(page)
    lead: 40
    Tile { size: 28; iconName: win.pageIcon(fr.page); color: win.pageTint(fr.page)
            parent: fr; x: 0; anchors.verticalCenter: parent.verticalCenter }
    Label {
        text: fr.st === "off" ? I.tr("Off") : fr.st === "paused" ? I.tr("Paused") : I.tr("On")
        color: fr.st === "" ? win.ui.accent : win.ui.text
        opacity: fr.st === "" ? 1 : 0.6
    }
    ThemeIconLoader { name: "go-next"; size: 14; opacity: 0.6 }
    MouseArea {
        parent: fr
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: win.openPageNamed(fr.page)
    }
}
