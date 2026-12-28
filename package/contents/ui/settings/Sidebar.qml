import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../code/constants.js" as C
import "../../code/i18n.js" as I

// The sidebar: name, search, the pages in groups (with "Off" / "Paused"),
// the mode switch at the bottom. With a search text it lists what was found.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: nav
    property string current: ""           // name of the page shown
    signal chosen(string name)            // a page was clicked
    property var results: []
    property int pick: 0
    function focusSearch() { entry.openOver(find, find.text); }
    // the window gets no keys from KWin: typing happens in a popup over the field
    TextEntryPopup {
        id: entry
        onEdited: (t) => find.text = t
        onKey: (k) => nav.keyPressed(k)
    }
    function keyPressed(k) {
        const n = results.length;
        if (k === Qt.Key_Escape) find.text = "";
        else if (!n) return;
        else if (k === Qt.Key_Down || k === Qt.Key_Tab) pick = (pick + 1) % n;
        else if (k === Qt.Key_Up) pick = (pick + n - 1) % n;
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) win.jump(results[pick]);
    }
    function runSearch() { results = win.search(find.text); pick = 0; }

    Layout.fillHeight: true
    Layout.preferredWidth: 252
    color: win.ui.sidebar
    radius: win.framed ? 10 : 0
    Rectangle { anchors.top: parent.top; anchors.right: parent.right; anchors.bottom: parent.bottom;
            width: 10; color: parent.color }
    Rectangle { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right;
            height: 10; color: parent.color }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 16
        spacing: 8
        RowLayout {
            objectName: "brand"
            spacing: 12
            Layout.leftMargin: 14; Layout.rightMargin: 12
            Layout.bottomMargin: 14            // room between the name and the search
            Image {
                source: "../../icons/kwinmanager.png"
                sourceSize: Qt.size(88, 88)    // twice the size: sharp on scaled screens
                Layout.preferredWidth: 44; Layout.preferredHeight: 44
                smooth: true; mipmap: true
            }
            Label { text: C.APP_NAME; font.bold: true; Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pointSize: Qt.application.font.pointSize + 4 }
        }
        TextField {
            id: find
            objectName: "searchField"
            Layout.fillWidth: true
            Layout.leftMargin: 12; Layout.rightMargin: 12
            placeholderText: I.tr("Search")
            leftPadding: 30
            ThemeIconLoader { x: 9; anchors.verticalCenter: parent.verticalCenter
                    name: "search"; size: 15; opacity: 0.6 }
            onTextChanged: nav.runSearch()
            readOnly: true
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor
                    onClicked: nav.focusSearch() }
        }
        Flickable {
            id: navFlick
            objectName: "navFlick"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: navCol.implicitHeight + 10
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { id: navBar; policy: ScrollBar.AsNeeded }
            ColumnLayout {
                id: navCol
                x: 10
                width: navFlick.width - 20
                spacing: 1
                // the pages
                Repeater {
                    model: find.text.trim() === "" ? win.nav : []
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0
                        Item { visible: !!modelData.air; implicitHeight: 10 }
                        Label {
                            visible: !!modelData.h
                            text: modelData.h || ""
                            Layout.fillWidth: true
                            Layout.topMargin: 12; Layout.leftMargin: 8; Layout.bottomMargin: 3
                            opacity: 0.6
                            font.bold: true
                            font.pointSize: Math.max(7, Qt.application.font.pointSize - 1)
                        }
                        SideItem {
                            visible: !!modelData.p
                            text: modelData.t || ""
                            page: modelData.p || ""
                            current: nav.current === modelData.p
                            onClicked: nav.chosen(modelData.p)
                        }
                    }
                }
                // what the search found
                Repeater {
                    model: nav.results
                    delegate: SideItem {
                        required property var modelData
                        required property int index
                        text: modelData.text
                        sub: modelData.sub
                        page: modelData.page
                        current: index === nav.pick
                        onClicked: { nav.pick = index; win.jump(modelData); }
                    }
                }
                Label {
                    visible: find.text.trim() !== "" && !nav.results.length
                    text: I.tr("No results")
                    opacity: 0.6
                    Layout.margins: 8
                }
            }
        }
        // the mode: Snapping or Tiling, the running one filled
        Rectangle { Layout.fillWidth: true; height: 1; color: win.ui.line }
        Segmented {
            objectName: "modeSwitch"
            Layout.fillWidth: true
            Layout.leftMargin: 12; Layout.rightMargin: 12; Layout.bottomMargin: 12
            options: [I.tr("Snapping"), I.tr("Tiling")]
            current: win.vm.tilingMode ? 1 : 0
            strong: true
            enabled: win.vm.modesAvailable
            onPicked: (i) => win.setMode(i === 1)
            ToolTip.visible: hovered && !win.vm.modesAvailable
            ToolTip.text: I.tr("Only one mode is switched on.")
        }
    }
}
