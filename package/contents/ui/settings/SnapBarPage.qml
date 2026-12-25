import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Settings page: the snap bar - look, behavior; shape, opening, closing and
// animation folded away under "Advanced".
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    readonly property bool on: win.cfg.snapEnabled
    PageTitle {
        page: "snapbar"; feature: "snapEnabled"; side: "snap"
        title: I.tr("Snap Bar")
        subtitle: I.tr("Drag a window to the top and pick a spot.")
    }
    // Live preview. The bar is scaled down when it doesn't
    // fit, so it is never cut off at the sides.
    Rectangle {
        id: stage
        Layout.fillWidth: true
        Layout.preferredHeight: demoHolder.height + 96
        opacity: win.cfg.snapEnabled ? 1 : 0.45
        radius: 12
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.darker(win.vm.pal.accent, 2.4) }
            GradientStop { position: 1.0; color: Qt.darker(win.vm.pal.accent, 1.4) }
        }
        AccentButton {
            anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: 10
            text: I.tr("Test on Screen"); icon.name: "media-playback-start"
            enabled: win.cfg.snapEnabled
            onClicked: win.vm.bar.demoBar()
        }
        Label {
            anchors.top: parent.top
            anchors.topMargin: 8
            anchors.horizontalCenter: parent.horizontalCenter
            text: I.tr("Preview")
            color: "white"
            opacity: 0.75
            font.pointSize: Math.max(7, Qt.application.font.pointSize - 1)
        }
        Item {
            id: demoHolder
            readonly property real fit: Math.min(1,
                    (stage.width - 40) / Math.max(1, demoBar.fullW))
            width: demoBar.fullW * fit
            height: demoBar.fullH * fit
            anchors.horizontalCenter: parent.horizontalCenter
            y: 34
            SnapBar {
                id: demoBar
                width: fullW
                height: fullH
                scale: demoHolder.fit
                transformOrigin: Item.TopLeft
                layouts: win.vm.barLayouts
                theme: win.vm.pal
                uiScale: win.cfg.barScale / 100
                thumbW: win.cfg.thumbWidth
                aspect: win.vm.screenAspect
                perRow: win.cfg.perRow
                cornerR: win.cfg.cornerRadius
                bgOpacity: win.cfg.barOpacity / 100
                showName: win.cfg.showLayoutName
                expanded: true
                hoverLayout: demoCycle.li
                hoverZone: demoCycle.zi
            }
        }
        Timer {
            id: demoCycle
            property int li: 0
            property int zi: 0
            interval: 900
            repeat: true
            running: win.visible && page.StackLayout.isCurrentItem
            onTriggered: {
                const ls = win.vm.barLayouts;
                if (!ls.length) return;
                zi++;
                if (li >= ls.length || zi >= ls[li].zones.length) { zi = 0;
                        li = (li + 1) % ls.length; }
            }
        }
    }

    Card {
        title: I.tr("Look")
        enabled: page.on
        SettingRow {
            text: I.tr("Style"); key: "themeMode"; keywords: "theme dark light color scheme"
            Segmented {
                options: [I.tr("System"), I.tr("Light"), I.tr("Dark")]
                current: win.cfg.themeMode
                onPicked: (i) => win.cfg.themeMode = i
            }
        }
        SwitchRow { text: I.tr("Use system accent color"); key: "useSystemAccent"
                keywords: "colour" }
        SettingRow {
            text: I.tr("Accent color"); key: "customAccent"; indent: true
            enabled: !win.cfg.useSystemAccent; keywords: "colour custom"
            desc: win.cfg.useSystemAccent ? I.tr("Turn off system color first.") : ""
        }
        Flow {
            id: swatchFlow
            property bool pickerOpen: false
            readonly property bool isCustom:
                    win.swatches.indexOf(win.cfg.customAccent.toLowerCase()) < 0
            Layout.fillWidth: true
            Layout.leftMargin: 18
            Layout.bottomMargin: 6
            spacing: 10
            enabled: !win.cfg.useSystemAccent
            opacity: enabled ? 1 : 0.4
            Repeater {
                model: win.swatches
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool sel: win.cfg.customAccent.toLowerCase() === modelData
                    width: 30; height: 30; radius: 15
                    color: modelData
                    border.width: sel ? 3 : 1
                    border.color: sel ? win.ui.text : win.ui.line
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { win.cfg.customAccent = parent.modelData;
                                swatchFlow.pickerOpen = false; }
                    }
                }
            }
            // rainbow circle: opens the free color picker
            Item {
                id: rainbowSwatch
            objectName: "rainbowSwatch"
                width: 30; height: 30
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        const c = getContext("2d");
                        c.reset();
                        const g = c.createConicalGradient(width / 2, height / 2, 0);
                        const stops = ["#ff0000", "#ff00ff", "#0000ff", "#00ffff", "#00ff00",
                                "#ffff00", "#ff0000"];
                        for (let i = 0; i < stops.length;
                                i++) g.addColorStop(i / (stops.length - 1), stops[i]);
                        c.beginPath();
                        c.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2);
                        c.fillStyle = g;
                        c.fill();
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 14; height: 14; radius: 7
                    visible: swatchFlow.isCustom
                    color: win.cfg.customAccent
                    border.width: 2
                    border.color: "white"
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 15
                    color: "transparent"
                    border.width: swatchFlow.isCustom || swatchFlow.pickerOpen ? 3 : 0
                    border.color: win.ui.text
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: swatchFlow.pickerOpen = !swatchFlow.pickerOpen
                }
                HoverHandler { id: rainbowHover }
                ToolTip.visible: rainbowHover.hovered
                ToolTip.text: I.tr("Custom color")
            }
        }
        ColorPicker {
            id: colorPicker
            objectName: "colorPicker"
            visible: swatchFlow.pickerOpen && !win.cfg.useSystemAccent
            Layout.fillWidth: true
            value: win.cfg.customAccent
            lineColor: win.ui.line
            onPicked: (c) => win.cfg.customAccent = colorPicker.hex(c)
        }
        SliderRow { text: I.tr("Size"); key: "barScale"; from: 60; to: 200; step: 5; unit: "%"
                keywords: "scale bigger" }
        SwitchRow { text: I.tr("Show names"); key: "showLayoutName"
                desc: I.tr("Layout and zone names in the bar.") }
        LinkRow { text: I.tr("Layouts"); target: "layouts"
                value: I.tr("%1 in the bar", win.vm.barLayouts.length) }
    }
    Card {
        title: I.tr("Behavior")
        enabled: page.on
        SwitchRow { text: I.tr("Show where the window lands"); key: "showPreview"
                keywords: "preview outline" }
        SwitchRow { text: I.tr("Small handle first"); key: "twoStage"
                desc: I.tr("The bar opens when you get closer.") }
        SliderRow { text: I.tr("Handle distance"); key: "peekDistance"; indent: true
                enabled: win.cfg.twoStage; from: 20; to: 400; step: 5; unit: "px"
                desc: I.tr("Where the handle appears.") }
    }
    Advanced {
        objectName: "snapbarAdvanced"
        summary: I.tr("Shape, opening, closing, animation")
        enabled: page.on
        Card {
            title: I.tr("Shape")
            SliderRow { text: I.tr("Layout width"); key: "thumbWidth"; from: 48; to: 160; step: 2
                    unit: "px"; keywords: "thumbnail" }
            SliderRow { text: I.tr("Layouts per row"); key: "perRow"; from: 0; to: 12
                    zero: I.tr("All") }
            SliderRow { text: I.tr("Corner radius"); key: "cornerRadius"; from: 0; to: 24
                    unit: "px"; keywords: "round" }
            SliderRow { text: I.tr("Opacity"); key: "barOpacity"; from: 40; to: 100; unit: "%"
                    keywords: "transparent background" }
        }
        Card {
            title: I.tr("Opening")
            SliderRow { text: I.tr("Distance from top"); key: "triggerDistance"; from: 2; to: 200
                    unit: "px"; desc: I.tr("Where the bar opens."); keywords: "trigger" }
            SliderRow { text: I.tr("Active width"); key: "activationWidth"; from: 10; to: 100
                    step: 5; unit: "%"; desc: I.tr("Part of the top edge that reacts.") }
            SliderRow { text: I.tr("Delay"); key: "showDelay"; from: 0; to: 600; step: 10
                    unit: "ms"; zero: I.tr("None"); keywords: "show" }
        }
        Card {
            title: I.tr("Closing")
            SliderRow { text: I.tr("Distance to close"); key: "hideMargin"; from: 0; to: 300
                    step: 2; unit: "px"; desc: I.tr("How far the window may move away.")
                    keywords: "hide" }
            SliderRow { text: I.tr("Close delay"); key: "hideDelay"; from: 0; to: 1000; step: 10
                    unit: "ms"; zero: I.tr("None"); keywords: "hide" }
        }
        Card {
            title: I.tr("Animation")
            SettingRow {
                text: I.tr("Motion"); key: "easingStyle"; keywords: "easing curve"
                SafeCombo {
                    implicitWidth: 200
                    model: [I.tr("Smooth"), I.tr("Quick"), I.tr("Bouncy"),
                            I.tr("Dynamic"), I.tr("Soft"), I.tr("Linear")]
                    currentIndex: win.cfg.easingStyle
                    onActivated: (i) => win.cfg.easingStyle = i
                }
            }
            SwitchRow { text: I.tr("Fade"); key: "fadeEnabled" }
            SliderRow { text: I.tr("Slide distance"); key: "slideDistance"; from: 0; to: 150
                    unit: "px"; zero: I.tr("None") }
            SliderRow { text: I.tr("Open duration"); key: "slideInDuration"; from: 0; to: 1000
                    step: 10; unit: "ms"; zero: I.tr("None"); keywords: "speed" }
            SliderRow { text: I.tr("Close duration"); key: "slideOutDuration"; from: 0; to: 1000
                    step: 10; unit: "ms"; zero: I.tr("None"); keywords: "speed" }
        }
    }
    RestoreButton { keys: win.vm.groupAppearance.concat(win.vm.groupBehavior, ["showPreview"]) }
}
