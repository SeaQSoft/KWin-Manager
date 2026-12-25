import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Settings page: layouts
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: sv3
    PageTitle {
        page: "layouts"
        title: I.tr("Layouts")
        subtitle: I.tr("Drag the cards to change the order in the snap bar. Double-click a card to edit it.")
    }

    RowLayout {
        spacing: 8
        AccentButton { text: I.tr("New layout"); icon.name: "list-add"; highlighted: true;
                onClicked: win.newLayout() }
        Item { Layout.fillWidth: true }
        AccentButton { text: I.tr("Restore default layouts"); icon.name: "edit-reset";
                onClicked: win.askReset() }
    }

    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.preferredHeight: contentHeight + 8
        interactive: false
        cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 220)))
        cellHeight: 196
        model: win.vm.layoutModel

        moveDisplaced: Transition { NumberAnimation { properties: "x,y"; duration: 180;
                easing.type: Easing.OutCubic } }
        move: Transition { NumberAnimation { properties: "x,y"; duration: 180;
                easing.type: Easing.OutCubic } }

        // Each cell is a drop target. Entering another cell
        // moves the dragged card there right away; saving
        // happens once on release.
        delegate: DropArea {
            id: cell
            required property int index
            required property string name
            required property bool shown
            required property string tree
            width: grid.cellWidth
            height: grid.cellHeight

            onEntered: function (drag) {
                const from = drag.source.cellIndex;
                if (from !== undefined && from !== cell.index && from >= 0)
                    win.vm.layoutModel.move(from, cell.index, 1);
            }

            Rectangle {
                id: card
                property int cellIndex: cell.index
                width: grid.cellWidth - 14
                height: grid.cellHeight - 14
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                radius: 12
                color: dragArea.drag.active ?
                        Qt.tint(win.ui.card,
                        Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b,
                        0.15)) : win.ui.card
                border.width: dragArea.drag.active ? 2 : 1
                border.color: dragArea.drag.active ? win.ui.accent : win.ui.line
                opacity: cell.shown ? 1 : 0.55
                scale: dragArea.drag.active ? 1.04 : 1
                Behavior on scale { NumberAnimation { duration: 120 } }

                Drag.active: dragArea.drag.active
                Drag.source: card
                Drag.hotSpot.x: width / 2
                Drag.hotSpot.y: height / 2

                states: State {
                    when: dragArea.drag.active
                    ParentChange { target: card; parent: grid }
                    AnchorChanges { target: card; anchors.horizontalCenter: undefined;
                            anchors.verticalCenter: undefined }
                    PropertyChanges { target: card; z: 100 }
                }

                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    drag.target: card
                    drag.threshold: 4
                    preventStealing: true
                    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onReleased: { card.Drag.drop(); win.vm.layouts.saveLayouts(); }
                    onDoubleClicked: win.editLayout(cell.index)
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 6

                    LayoutPreview {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 92
                        treeJson: cell.tree
                        aspect: win.vm.screenAspect
                        zoneColor: win.ui.zone
                        borderColor: win.ui.zoneBorder
                        frameColor: win.ui.window
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "⠿"; opacity: 0.45 }
                        Label { text: I.layoutName(cell.name); Layout.fillWidth: true;
                                elide: Text.ElideRight; font.bold: true }
                        Label { text: (cell.index + 1); opacity: 0.45 }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        CheckBox {
                            text: I.tr("In bar")
                            checked: cell.shown
                            onToggled: { win.vm.layoutModel.setProperty(cell.index, "shown",
                                    checked); win.vm.layouts.saveLayouts(); }
                        }
                        Item { Layout.fillWidth: true }
                        ToolButton {
                            icon.name: "document-edit"
                            ToolTip.visible: hovered; ToolTip.text: I.tr("Edit")
                            onClicked: win.editLayout(cell.index)
                        }
                        ToolButton {
                            icon.name: "edit-copy"
                            ToolTip.visible: hovered; ToolTip.text: I.tr("Duplicate")
                            onClicked: win.duplicateLayout(cell.index)
                        }
                        ToolButton {
                            icon.name: "edit-delete"
                            enabled: win.vm.layoutModel.count > 1
                            ToolTip.visible: hovered; ToolTip.text: I.tr("Delete")
                            onClicked: win.askDelete(cell.index)
                        }
                    }
                }
            }
        }
    }
}
