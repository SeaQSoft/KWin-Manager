import QtQuick
import QtQuick.Controls
import org.kde.plasma.core as PlasmaCore
import "../core"

// The Window Picker on the screen: a see-through panel over the free room,
// the windows as cards (live picture, title). Click: fills the room. Drag:
// the part under the cursor lights up, let go there. X: closes the window.
// Keys: arrows choose, Enter or Space place, Esc closes. A popup, because
// KWin gives keys only to popups of a script.
PlasmaCore.Dialog {
    id: view
    required property PickerController picker
    required property ColorScheme colors
    // the room it shows; kept while it closes, so it never jumps elsewhere
    property var room: ({ x: 0, y: 0, width: 10, height: 10 })
    // (updated from the panel: a Dialog takes only items)
    // Closing: it slides a little towards the nearest screen edge, shrinks and
    // fades there, then hides.
    property bool closing: false
    function towards() {
        const a = picker.anchorArea, r = room;
        if (!a) return { x: 0, y: 0 };
        const d = [{ v: r.x - a.x, x: -1, y: 0 },
                   { v: a.x + a.width - r.x - r.width, x: 1, y: 0 },
                   { v: r.y - a.y, x: 0, y: -1 },
                   { v: a.y + a.height - r.y - r.height, x: 0, y: 1 }];
        d.sort(function (p, q) { return p.v - q.v; });
        return { x: d[0].x * 40, y: d[0].y * 40 };
    }
    location: PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Types.NoBackground
    // Bypass: KWin must not place it itself (it would land over the snapped
    // window); Popup: KWin gives keys to popups of a script
    flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.Popup
    // a click beside it ends it too, but we hide it ourselves: so it fades out
    // at its own place, and the focus stays where the user clicked
    hideOnWindowDeactivate: false
    visible: picker.open || closing
    x: room.x; y: room.y
    onActiveChanged: if (!active && picker.open) picker.dismiss()
    onVisibleChanged: if (!visible && picker.open) picker.dismiss()

    Item {
        id: panel
        width: view.room.width; height: view.room.height
        focus: true
        // the same color as the snap preview (accent, or neutral if turned off)
        readonly property bool useAccent: view.picker.settings.previewAccent
        readonly property color accent: useAccent ? view.colors.bar.accent :
                (view.colors.bar.dark ? "#ffffff" : "#202020")
        readonly property int cols: Math.max(1, Math.min(view.picker.cards.length,
                Math.floor((width - 32) / 240)))
        readonly property real cardW: Math.min(260, (width - 32 - (cols - 1) * 16) / cols)
        property var target: null          // { rect, part } while a card is dragged

        Rectangle {                        // the see-through ground
            anchors.fill: parent; anchors.margins: 6
            radius: 12
            // the preview's color, a bit stronger: it must show on any wallpaper
            color: Qt.rgba(panel.accent.r * 0.6, panel.accent.g * 0.6, panel.accent.b * 0.6,
                    panel.useAccent ? 0.45 : 0.30)
            border.width: 2
            border.color: Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b,
                    panel.useAccent ? 0.95 : 0.55)
        }
        Rectangle {                        // where a dragged card lands
            visible: !!panel.target
            x: panel.target ? panel.target.rect.x - view.room.x + 10 : 0
            y: panel.target ? panel.target.rect.y - view.room.y + 10 : 0
            width: panel.target ? panel.target.rect.width - 20 : 0
            height: panel.target ? panel.target.rect.height - 20 : 0
            radius: 12
            color: Qt.rgba(panel.accent.r, panel.accent.g, panel.accent.b, 0.22)
            border.color: panel.accent; border.width: 2
        }
        MouseArea {                        // a click on a free spot closes it (cards lie above)
            objectName: "pickerGround"
            anchors.fill: parent
            onClicked: view.picker.close()
        }
        Flow {
            id: flow
            anchors.centerIn: parent
            width: panel.cols * panel.cardW + (panel.cols - 1) * spacing
            spacing: 16
            Repeater {
                model: view.picker.cards
                delegate: PickerCard {
                    picker: view.picker
                    room: view.room
                    accent: panel.accent
                    cardW: panel.cardW
                    current: index === view.picker.selected
                    onAiming: (t) => panel.target = t
                }
            }
        }
        Keys.onPressed: (e) => {
            const p = view.picker, n = p.cards.length;
            if (e.key === Qt.Key_Escape) p.close();
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down || e.key === Qt.Key_Tab)
                p.selected = (p.selected + 1) % n;
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up || e.key === Qt.Key_Backtab)
                p.selected = (p.selected + n - 1) % n;
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)
                p.choose(p.selected, p.free, "all");
            else return;
            e.accepted = true;
        }
        // the keys come to the panel as soon as the picker shows up
        Connections {
            target: view.picker
            function onFreeChanged() { if (view.picker.free) view.room = view.picker.free; }
            function onOpenChanged() {
                if (view.picker.open) {
                    outro.stop(); view.closing = false;
                    panel.opacity = 1; panel.scale = 1; shift.x = 0; shift.y = 0;
                    panel.forceActiveFocus();
                    return;
                }
                if (!view.visible) return;
                const t = view.towards();
                outX.to = t.x; outY.to = t.y;
                view.closing = true;
                outro.restart();
            }
        }
        transform: Translate { id: shift }
        ParallelAnimation {
            id: outro
            NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 170 }
            NumberAnimation { target: panel; property: "scale"; to: 0.94; duration: 170;
                    easing.type: Easing.InCubic }
            NumberAnimation { id: outX; target: shift; property: "x"; duration: 170;
                    easing.type: Easing.InCubic }
            NumberAnimation { id: outY; target: shift; property: "y"; duration: 170;
                    easing.type: Easing.InCubic }
            onFinished: view.closing = false
        }
    }
}
