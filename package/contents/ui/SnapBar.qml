import QtQuick
import "../code/i18n.js" as I
import "../code/barmetrics.js" as M

// The snap bar itself. Collapsed it is just a small handle, expanded it
// shows a thumbnail for every layout.
Item {
    id: bar

    property var layouts: []
    property var theme: null
    property real uiScale: 1.0
    property int thumbW: 72
    property real aspect: 0.5625
    property int perRow: 0
    property int cornerR: 8
    property real bgOpacity: 0.96
    property int hoverLayout: -1
    property int hoverZone: -1
    property bool showName: false
    property bool expanded: true
    property int animDuration: 220
    property int easingType: Easing.OutCubic

    readonly property real s: uiScale
    readonly property int count: layouts ? layouts.length : 0
    // sizes come from barmetrics.js - the controller finds zones with the same numbers
    readonly property var m: M.metrics({ scale: s, thumbW: thumbW, aspect: aspect,
            perRow: perRow, showName: showName, count: count })
    readonly property int pad: m.pad
    readonly property int gapT: m.gap
    readonly property int tw: m.tw
    readonly property int th: m.th
    readonly property int cols: m.cols
    readonly property int rows: m.rows
    readonly property int nameH: m.nameH
    readonly property int fullW: m.fullW
    readonly property int fullH: m.fullH
    readonly property int pillW: m.pillW
    readonly property int pillH: m.pillH

    readonly property color cBg: theme ? theme.barBg : "#2b2b2b"
    readonly property color cBorder: theme ? theme.barBorder : Qt.rgba(1, 1, 1, 0.1)
    readonly property color cZone: theme ? theme.zone : "#5a5a5a"
    readonly property color cZoneBorder: theme ? theme.zoneBorder : Qt.rgba(1, 1, 1, 0.12)
    readonly property color cAccent: theme ? theme.accent : "#4cc2ff"
    readonly property color cText: theme ? theme.text : "white"

    width: expanded ? fullW : pillW
    height: expanded ? fullH : pillH
    Behavior on width  { NumberAnimation { duration: bar.animDuration;
            easing.type: bar.easingType } }
    Behavior on height { NumberAnimation { duration: bar.animDuration;
            easing.type: bar.easingType } }

    // Soft shadow: filled shapes, each a little bigger than the one before and
    // barely visible. They overlap without gaps, so no line shows at the edge.
    Repeater {
        model: 14
        Rectangle {
            required property int index
            anchors.fill: parent
            anchors.margins: -index * bar.s
            anchors.topMargin: (4 - index) * bar.s
            anchors.bottomMargin: -(index + 4) * bar.s
            radius: bg.radius + index * bar.s
            color: Qt.rgba(0, 0, 0, 0.013 * bar.bgOpacity)
        }
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Math.min(height / 2, bar.cornerR * bar.s)
        color: Qt.rgba(bar.cBg.r, bar.cBg.g, bar.cBg.b, bar.bgOpacity)
        border.width: 1
        border.color: bar.cBorder
    }

    // grip line shown while collapsed
    Rectangle {
        anchors.centerIn: parent
        width: Math.round(36 * bar.s)
        height: Math.max(3, Math.round(4 * bar.s))
        radius: height / 2
        color: bar.cText
        opacity: bar.expanded ? 0 : 0.45
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    Item {
        anchors.fill: parent
        clip: true

        Item {
            id: inner
            width: bar.fullW
            height: bar.fullH
            x: Math.round((parent.width - bar.fullW) / 2)
            opacity: bar.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Math.round(bar.animDuration * 0.7) } }

            Grid {
                x: bar.pad
                y: bar.pad
                columns: bar.cols
                rowSpacing: bar.gapT
                columnSpacing: bar.gapT

                Repeater {
                    model: bar.layouts

                    delegate: Item {
                        id: thumb
                        required property var modelData
                        required property int index
                        readonly property bool layoutHot: index === bar.hoverLayout
                        width: bar.tw
                        height: bar.th

                        Repeater {
                            model: thumb.modelData.zones
                            delegate: Rectangle {
                                id: zone
                                required property var modelData
                                required property int index
                                readonly property bool hot: thumb.layoutHot &&
                                        index === bar.hoverZone
                                // half the gap between two zones
                                readonly property real g: Math.max(1, Math.round(2 * bar.s))
                                readonly property bool atL: modelData.x < 0.001
                                readonly property bool atT: modelData.y < 0.001
                                readonly property bool atR: modelData.x + modelData.w > 0.999
                                readonly property bool atB: modelData.y + modelData.h > 0.999
                                // round only at the layout's own corners (needs Qt 6.7;
                                // before that every corner is slightly round)
                                readonly property real round: Math.round(5 * bar.s)
                                Component.onCompleted: {
                                    if (zone.topLeftRadius === undefined) return;
                                    zone.topLeftRadius = Qt.binding(() => atL && atT ? round : 1);
                                    zone.topRightRadius = Qt.binding(() => atR && atT ? round : 1);
                                    zone.bottomLeftRadius = Qt.binding(() =>
                                            atL && atB ? round : 1);
                                    zone.bottomRightRadius = Qt.binding(() =>
                                            atR && atB ? round : 1);
                                }
                                readonly property int x1: Math.round(modelData.x * thumb.width +
                                        (atL ? 0 : g))
                                readonly property int y1: Math.round(modelData.y * thumb.height +
                                        (atT ? 0 : g))
                                readonly property int x2: Math.round((modelData.x +
                                        modelData.w) * thumb.width - (atR ? 0 : g))
                                readonly property int y2: Math.round((modelData.y +
                                        modelData.h) * thumb.height - (atB ? 0 : g))
                                x: x1
                                y: y1
                                width: Math.max(2, x2 - x1)
                                height: Math.max(2, y2 - y1)
                                radius: Math.max(1, Math.round(2 * bar.s))
                                color: hot ? bar.cAccent : bar.cZone
                                border.width: hot ? 0 : 1
                                border.color: bar.cZoneBorder
                                Behavior on color { ColorAnimation { duration: 90 } }
                            }
                        }
                    }
                }
            }

            Text {
                visible: bar.showName
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Math.round(bar.pad * 0.6)
                width: parent.width - 2 * bar.pad
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                color: bar.cText
                opacity: 0.85
                font.pixelSize: Math.round(12 * bar.s)
                text: (bar.hoverLayout >= 0 && bar.hoverLayout < bar.count)
                      ? bar.layouts[bar.hoverLayout].name +
                              (bar.hoverZone >= 0 ? "  ·  " + I.tr("Zone %1", bar.hoverZone + 1) :
                              "")
                      : I.tr("Drop the window onto a zone")
            }
        }
    }
}
