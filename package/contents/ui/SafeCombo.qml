import QtQuick
import QtQuick.Controls

// A ComboBox whose list drops down right below the box, as wide as the box.
// Qt's own popups land in the wrong place inside a window KWin made (see
// settings/Shade.qml), so the list here is a plain item drawn on top of the
// window's content: below the box, or above it when there is no room below.
// Use it like a ComboBox (model, textRole, currentIndex, onActivated,
// displayText, popup.onAboutToShow).
ComboBox {
    id: cb
    property int topSpace: 46          // keep clear of the editor's title bar
    readonly property int rowH: 30

    // Qt's popup only announces the opening; it closes again at once
    popup: Popup {
        width: 0; height: 0; padding: 0
        onAboutToShow: Qt.callLater(cb.openList)
        onOpened: close()
    }

    property Item dropList: null            // the open list (null while closed)
    function openList() {
        const host = cb.Window.contentItem;
        if (!host || cb.count === 0) return;
        if (dropList) dropList.destroy();
        dropList = listComponent.createObject(host, { box: cb });
    }
    function closeList() { if (dropList) { dropList.destroy(); dropList = null; } }
    function choose(i) {
        closeList();
        if (i >= 0 && i < count) { currentIndex = i; activated(i); }
    }
    Component.onDestruction: closeList()

    Component {
        id: listComponent
        Item {
            id: dropLayer
            property Item box
            anchors.fill: parent
            z: 10000
            // a click anywhere else closes the list
            MouseArea { anchors.fill: parent; onPressed: dropLayer.box.closeList() }

            Rectangle {
                id: panel
                readonly property point at: dropLayer.box.mapToItem(dropLayer, 0, 0)
                readonly property int want: dropLayer.box.count * dropLayer.box.rowH + 8
                readonly property int below: dropLayer.height - (at.y + dropLayer.box.height) - 10
                readonly property int above: at.y - dropLayer.box.topSpace
                readonly property bool down: below >= want || below >= above
                x: at.x
                width: dropLayer.box.width
                height: Math.min(want, Math.max(dropLayer.box.rowH + 8, down ? below : above))
                y: down ? at.y + dropLayer.box.height + 2 : at.y - height - 2
                radius: 6
                color: dropLayer.box.palette.base
                border.width: 1
                border.color: Qt.rgba(dropLayer.box.palette.text.r, dropLayer.box.palette.text.g,
                                      dropLayer.box.palette.text.b, 0.25)

                ListView {
                    id: lv
                    property Item box: dropLayer.box
                    anchors.fill: parent
                    anchors.margins: 4
                    clip: true
                    model: box ? box.count : 0
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    Component.onCompleted: if (box) positionViewAtIndex(Math.max(0,
                            box.currentIndex), ListView.Contain)
                    delegate: Rectangle {
                        id: row
                        required property int index
                        readonly property Item box: ListView.view ? ListView.view.box : null
                        readonly property bool current: !!box && index === box.currentIndex
                        width: ListView.view ? ListView.view.width : 0
                        height: box ? box.rowH : 30
                        radius: 4
                        color: !box ? "transparent"
                               : (rowMouse.containsMouse || current)
                                 ? Qt.rgba(box.palette.highlight.r, box.palette.highlight.g,
                                           box.palette.highlight.b, current ? 0.85 : 0.35)
                                 : "transparent"
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 10
                            width: parent.width - 20
                            elide: Text.ElideRight
                            text: row.box ? row.box.textAt(row.index) : ""
                            color: !row.box ? "black" :
                                    (row.current ? row.box.palette.highlightedText :
                                    row.box.palette.text)
                        }
                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: if (row.box) row.box.choose(row.index)
                        }
                    }
                }
            }
        }
    }
}
