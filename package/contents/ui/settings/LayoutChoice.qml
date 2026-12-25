import QtQuick
import QtQuick.Controls
import "../../code/i18n.js" as I
import "../../code/tiling.js" as T

// One tiling layout to pick: a small picture with four windows (own layouts:
// one per zone) and its name.
// Needs `win` (the SettingsPage) in its context.
Rectangle {
    id: lc
    property var choice
    readonly property var modelData: choice
    readonly property bool sel: win.cfg.tileLayout === modelData.id
    readonly property int shown: modelData.own ?
            Math.max(2,
            (win.vm.tiling.zonesOf(modelData.id) || []).length) : 4
    width: 138; height: 112
    radius: 8
    color: sel ?
            Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.16)
               : (lcMouse.containsMouse ?
                       Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b,
                       0.06) : "transparent")
    border.width: sel ? 2 : 1
    border.color: sel ? win.ui.accent : win.ui.line
    Item {
        id: lcBox
        x: 14; y: 12; width: lc.width - 28; height: 60
        Repeater {
            // laid out on a real screen size, then scaled down: on a tiny box
            // "Spiral" and "Dwindle" would fall back to a grid (MIN_CELL)
            model: T.arrange(lc.modelData.id, lc.shown,
                    { x: 0, y: 0, width: 1600, height: 900 },
                    { gap: 30, ratio: 0.55, masters: 1, flip: win.cfg.tileFlip,
                      zones: win.vm.tiling.zonesOf(lc.modelData.id) })
            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property real kx: lcBox.width / 1600
                readonly property real ky: lcBox.height / 900
                x: modelData.x * kx; y: modelData.y * ky
                width: modelData.width * kx; height: modelData.height * ky
                radius: 2
                color: index === 0 ? win.ui.accent :
                        Qt.rgba(win.ui.accent.r, win.ui.accent.g,
                        win.ui.accent.b, 0.45)
                opacity: lc.modelData.id === "monocle" && index < 3 ? 0 : 1
            }
        }
    }
    Label {
        x: 6; width: lc.width - 12
        y: 76; height: lc.height - 80
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        lineHeight: 0.9
        elide: Text.ElideRight
        text: lc.modelData.own ? I.layoutName(lc.modelData.text) :
                I.tr(lc.modelData.text)
        font.bold: lc.sel
    }
    MouseArea { id: lcMouse; anchors.fill: parent; hoverEnabled: true;
            onClicked: win.cfg.tileLayout = lc.modelData.id }
}
