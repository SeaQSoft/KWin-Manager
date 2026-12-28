import QtQuick
import QtQuick.Controls
import org.kde.kwin as KWin
import "../core"
import "../../code/freespace.js" as F

// One window in the Window Picker: live picture and title. Click places it in
// the whole room, dragging it places it in the part under the cursor, the X
// closes the real window. aiming(target) tells the panel where it would land.
Item {
    id: card
    required property PickerController picker
    required property var modelData
    required property int index
    required property var room
    required property color accent
    required property real cardW
    property bool current: false
    signal aiming(var target)
    width: cardW; height: Math.round(cardW * 0.62) + 30

    Rectangle {
        id: face
        width: card.width; height: card.height
        radius: 12
        color: Qt.rgba(1, 1, 1, area.containsMouse || card.current ? 0.16 : 0.08)
        border.color: card.current ? card.accent : Qt.rgba(1, 1, 1, 0.18)
        border.width: card.current ? 2 : 1
        Behavior on x { enabled: !area.drag.active; NumberAnimation { duration: 160 } }
        Behavior on y { enabled: !area.drag.active; NumberAnimation { duration: 160 } }
        KWin.WindowThumbnail {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 8
            height: parent.height - 38
            wId: card.modelData.w.internalId
        }
        Label {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: 8
            elide: Text.ElideRight
            color: "white"
            text: card.modelData.title
        }
        Rectangle {                        // X: closes the real window
            visible: (area.containsMouse || card.current) && card.modelData.w.closeable !== false
            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6
            width: 24; height: 24; radius: 12
            color: xArea.containsMouse ? "#e0443e" : Qt.rgba(0, 0, 0, 0.5)
            // drawn, not a letter: a letter sits higher or lower with every font
            Repeater {
                model: [45, -45]
                Rectangle {
                    required property int modelData
                    objectName: "closeStroke"
                    x: 6; y: 11; width: 12; height: 2; radius: 1
                    rotation: modelData; antialiasing: true
                    color: "white"
                }
            }
            MouseArea {
                id: xArea
                anchors.fill: parent; hoverEnabled: true
                onClicked: card.picker.closeWindow(card.index)
            }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        z: -1
        drag.target: face
        property var where: null
        onPositionChanged: (m) => {
            if (!drag.active) return;
            const g = mapToGlobal(m.x, m.y), r = card.room;
            const inside = g.x >= r.x && g.y >= r.y && g.x <= r.x + r.width &&
                    g.y <= r.y + r.height;
            where = inside ? F.dropTarget(r, g, card.picker.minArea) : null;
            card.aiming(where);
        }
        onReleased: {
            const wasDrag = drag.active || face.x !== 0 || face.y !== 0;
            const w = where;
            face.x = 0; face.y = 0; where = null; card.aiming(null);
            if (!wasDrag) card.picker.choose(card.index, card.room, "all");
            else if (w) card.picker.choose(card.index, w.rect, w.part);
        }
    }
}
