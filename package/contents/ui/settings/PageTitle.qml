import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Head of a page: colored tile, title, one line about it - and for a feature
// its switch, plus a note when it is off or paused in the other mode.
// feature: the setting that switches it; side: "snap" or "tile" (paused in
// the other mode).
// Needs `win` (the SettingsPage) in its context.
ColumnLayout {
    id: pt
    property string title
    property string subtitle: ""
    property string icon: win.pageIcon(pt.page)
    property color tint: win.pageTint(pt.page)
    property string page: ""
    property string feature: ""
    property string side: ""
    readonly property bool on: feature === "" || win.cfg[feature]
    readonly property bool paused: on && feature !== "" &&
            (side === "snap" ? win.vm.tilingMode : side === "tile" ? !win.vm.tilingMode : false)
    Layout.fillWidth: true
    Layout.bottomMargin: 4
    spacing: 14
    RowLayout {
        Layout.fillWidth: true
        spacing: 14
        Tile { size: 42; iconName: pt.icon; color: pt.tint }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Label { text: pt.title; font.bold: true; Layout.fillWidth: true; wrapMode: Text.WordWrap
                    font.pointSize: Qt.application.font.pointSize + 6 }
            Label { text: pt.subtitle; visible: pt.subtitle !== ""; opacity: 0.65
                    wrapMode: Text.WordWrap; Layout.fillWidth: true }
        }
        AccentSwitch {
            objectName: "featureSwitch"
            visible: pt.feature !== ""
            checked: pt.on
            onToggled: win.cfg[pt.feature] = checked
        }
    }
    Rectangle {
        objectName: "featureBanner"
        visible: !pt.on || pt.paused
        Layout.fillWidth: true
        implicitHeight: bannerRow.implicitHeight + 14
        radius: 10
        color: Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.16)
        RowLayout {
            id: bannerRow
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 8
            spacing: 12
            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: !pt.on ? I.tr("%1 is off. Turn it on to change these settings.", pt.title)
                        : (pt.side === "tile" ? I.tr("Paused in Snapping mode.")
                                              : I.tr("Paused in Tiling mode."))
            }
            AccentButton {
                visible: !pt.on || win.vm.modesAvailable
                text: !pt.on ? I.tr("Turn On") : (pt.side === "tile" ?
                        I.tr("Switch to Tiling") : I.tr("Switch to Snapping"))
                onClicked: {
                    if (!pt.on) win.cfg[pt.feature] = true;
                    else win.setMode(pt.side === "tile");
                }
            }
        }
    }
}
