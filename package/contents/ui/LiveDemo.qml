import QtQuick
import "../code/demoscenes.js" as DS
import QtQuick.Controls
import QtQuick.Layouts
import "../code/i18n.js" as I

// Animated live preview for the settings pages: a small screen where the
// windows act out what the feature does (screen edges, magnet, tiling,
// swapping). Same look as the snap bar preview on the Appearance page.
// Every scene is a list of frames; a frame says where each window is, the
// cursor, the preview outline and a caption. The windows glide between them.
Rectangle {
    id: demo
    property var vm
    property string kind: "edges"         // edges | magnet | tiling | swap
    property bool running: true
    property bool active: true            // feature switched on (else dimmed)
    readonly property var cfg: vm ? vm.settings : null

    Layout.fillWidth: true
    implicitHeight: 300
    radius: 12
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0;
                color: Qt.darker(demo.vm ? demo.vm.pal.accent : "#3daee9", 2.4) }
        GradientStop { position: 1.0;
                color: Qt.darker(demo.vm ? demo.vm.pal.accent : "#3daee9", 1.4) }
    }

    Label {
        anchors.top: parent.top; anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        text: I.tr("Live preview")
        color: "white"; opacity: 0.75
        font.pointSize: Math.max(7, Qt.application.font.pointSize - 1)
    }

    // ------------------------------------------------------------ screen
    Rectangle {
        id: bezel
        readonly property real sw: Math.min(demo.width - 60, (demo.height - 92) * 16 / 9)
        width: sw + 14; height: sw * 9 / 16 + 14
        anchors.horizontalCenter: parent.horizontalCenter
        y: 32
        radius: 9
        color: "#15181d"
        opacity: demo.active ? 1 : 0.45
        Rectangle {
            id: scr
            x: 7; y: 7
            width: bezel.sw; height: bezel.sw * 9 / 16
            radius: 4
            clip: true
            gradient: Gradient {
                GradientStop { position: 0.0;
                        color: Qt.darker(demo.vm ? demo.vm.pal.accent : "#3daee9", 2.0) }
                GradientStop { position: 1.0;
                        color: Qt.darker(demo.vm ? demo.vm.pal.accent : "#3daee9", 1.3) }
            }

            // where the window will land
            Rectangle {
                id: pv
                readonly property var now: demo.frame.pv || null
                property var r: null
                onNowChanged: if (now) r = now
                visible: opacity > 0.01
                opacity: now ? 1 : 0
                x: (r ? r[0] : 0.5) * scr.width; y: (r ? r[1] : 0.5) * scr.height
                width: (r ? r[2] : 0) * scr.width; height: (r ? r[3] : 0) * scr.height
                radius: 5
                color: Qt.rgba(1, 1, 1, 0.16)
                border.width: 2
                border.color: Qt.rgba(1, 1, 1, 0.75)
                Behavior on opacity { NumberAnimation { duration: 160 } }
                Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 220;
                        easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 220;
                        easing.type: Easing.OutCubic } }
            }

            // the windows
            Repeater {
                model: demo.names
                delegate: Rectangle {
                    id: mw
                    required property string modelData
                    required property int index
                    readonly property var cur: demo.frame.w ? demo.frame.w[modelData] : null
                    property var last: null
                    onCurChanged: if (cur) last = cur
                    // a closed window fades where it was
                    readonly property var r: cur || last
                    readonly property bool lifted: (demo.frame.lift || "") === modelData
                    z: lifted ? 10 : (demo.frame.top === modelData ? 5 : index)
                    opacity: cur ? 1 : 0
                    scale: cur ? 1 : 0.85
                    x: (r ? r[0] : 0.4) * scr.width
                    y: (r ? r[1] : 0.4) * scr.height
                    width: Math.max(6, (r ? r[2] : 0.2) * scr.width)
                    height: Math.max(6, (r ? r[3] : 0.2) * scr.height)
                    radius: 4
                    color: Qt.rgba(1, 1, 1, index === 0 ? 0.95 : 0.8)
                    border.width: lifted ? 2 : 0
                    border.color: demo.vm ? demo.vm.ui.accent : "#3daee9"
                    Behavior on x { NumberAnimation { duration: demo.speed;
                            easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: demo.speed;
                            easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: demo.speed;
                            easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: demo.speed;
                            easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                    Behavior on scale { NumberAnimation { duration: 220;
                            easing.type: Easing.OutBack } }
                    Rectangle {        // title bar
                        width: parent.width; height: Math.min(10, parent.height / 3); radius: 4
                        color: Qt.rgba(0, 0, 0, 0.5)
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 3;
                                color: parent.color }
                    }
                    Label {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 4
                        text: mw.modelData
                        color: "#1b1e23"
                        font.bold: true
                        visible: parent.height > 22
                    }
                }
            }

            // a thin glowing line where two edges stick (magnet)
            Rectangle {
                property var l: demo.frame.glow || null
                visible: opacity > 0.01
                opacity: l ? 1 : 0
                x: (l ? l[0] : 0) * scr.width - 2; y: (l ? l[1] : 0) * scr.height
                width: 4; height: (l ? l[2] : 0) * scr.height
                radius: 2
                color: "white"
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on x { NumberAnimation { duration: demo.speed;
                        easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: demo.speed;
                        easing.type: Easing.OutCubic } }
            }

            Rectangle {
                property var l: demo.frame.glowH || null
                visible: opacity > 0.01
                opacity: l ? 1 : 0
                x: (l ? l[0] : 0) * scr.width; y: (l ? l[1] : 0) * scr.height - 2
                height: 4; width: (l ? l[2] : 0) * scr.width
                radius: 2
                color: "white"
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on y { NumberAnimation { duration: demo.speed;
                        easing.type: Easing.OutCubic } }
            }

            // the mouse pointer
            Canvas {
                id: cursor
                property var c: demo.frame.cur || null
                width: 14; height: 18
                z: 20
                visible: opacity > 0.01
                opacity: c ? 1 : 0
                x: (c ? c[0] : 0.5) * scr.width - 1; y: (c ? c[1] : 0.5) * scr.height - 1
                Behavior on x { NumberAnimation { duration: demo.speed;
                        easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: demo.speed;
                        easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 200 } }
                onPaint: {
                    const g = getContext("2d");
                    g.reset();
                    g.beginPath();
                    g.moveTo(1, 1); g.lineTo(1, 15); g.lineTo(5, 11.5); g.lineTo(8, 17);
                            g.lineTo(10.5, 16); g.lineTo(7.6, 10.4); g.lineTo(12.5, 10.4);
                    g.closePath();
                    g.fillStyle = "white"; g.fill();
                    g.lineWidth = 1.2; g.strokeStyle = "#111"; g.stroke();
                }
            }
        }
    }

    // caption under the screen
    Label {
        anchors.top: bezel.bottom; anchors.topMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 40
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: demo.active ? (demo.frame.text || "") : I.tr("Switched off")
        color: "white"
        font.bold: true
    }

    // ------------------------------------------------------------ scenes
    property int speed: 480
    property var frames: []
    property var names: []
    property int step: 0
    readonly property var frame: frames.length ? frames[step % frames.length] : ({})

    function build() {
        const tl = vm ? vm.tiling : null;
        const s = kind === "edges" ? DS.edges(cfg) : kind === "magnet" ? DS.magnet(cfg)
                : kind === "tiling" ? DS.tiling(cfg, tl) : kind === "swap" ? DS.swap() : null;
        names = s ? s.names : [];
        frames = s ? s.frames : [];
        step = 0;
    }

    Timer {
        interval: 1150
        repeat: true
        running: demo.running && demo.active && demo.frames.length > 0
        onTriggered: demo.step = (demo.step + 1) % demo.frames.length
    }

    onKindChanged: build()
    onVmChanged: build()
    Component.onCompleted: build()
    // rebuild when the settings behind a scene change
    Connections {
        target: demo.cfg
        ignoreUnknownSignals: true
        function onEdgeTopChanged() { if (demo.kind === "edges") demo.build(); }
        function onMagnetGapChanged() { if (demo.kind === "magnet") demo.build(); }
        function onTileLayoutChanged() { if (demo.kind === "tiling") demo.build(); }
        function onTileRatioChanged() { if (demo.kind === "tiling") demo.build(); }
        function onTileMastersChanged() { if (demo.kind === "tiling") demo.build(); }
        function onTileFlipChanged() { if (demo.kind === "tiling") demo.build(); }
        function onTileRulesOnChanged() { if (demo.kind === "tiling") demo.build(); }
        function onTileRulesChanged() { if (demo.kind === "tiling") demo.build(); }
        function onTileSingleWidthChanged() { if (demo.kind === "tiling") demo.build(); }
    }
}
