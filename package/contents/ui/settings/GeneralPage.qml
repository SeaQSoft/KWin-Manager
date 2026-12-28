import QtQuick
import QtQuick.Controls
import ".."
import "../../code/i18n.js" as I
import "../../code/ease.js" as Ease

// Settings page: general - what all features share: spacing, windows, motion
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    // Glide can be installed or switched on elsewhere while this page is open
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: page.visible && page.Window.visibility !== Window.Hidden
        onTriggered: win.vm.glide.refresh()
    }
    PageTitle {
        page: "general"
        title: I.tr("General")
        subtitle: I.tr("Shared by all features.")
    }
    Card {
        title: I.tr("Spacing")
        SliderRow { text: I.tr("Between windows"); key: "windowGap"; from: 0; to: 48; unit: "px"
                zero: I.tr("None"); keywords: "gap space margin" }
        SliderRow { text: I.tr("To screen edge"); key: "edgeMargin"; from: 0; to: 48; unit: "px"
                zero: I.tr("None"); keywords: "gap margin space" }
    }
    Card {
        title: I.tr("Windows")
        SwitchRow { text: I.tr("Restore size when dragged away"); key: "restoreSize"
                keywords: "original unsnap" }
        SwitchRow { text: I.tr("Previews in accent color"); key: "previewAccent"
                desc: I.tr("Off: neutral frame."); keywords: "colour outline" }
    }
    Card {
        title: I.tr("Motion")
        SwitchRow { text: I.tr("Animate windows"); key: "tileAnimate"; keywords: "glide"
                desc: I.tr("Windows glide and resize smoothly when they snap, swap or tile.") }
        SliderRow { text: I.tr("Duration"); key: "tileAnimMs"; indent: true
                enabled: win.cfg.tileAnimate; from: 80; to: 500; step: 10; unit: "ms"
                keywords: "speed animation" }
        SettingRow {
            text: I.tr("Curve"); key: "motionCurve"; indent: true
            enabled: win.cfg.tileAnimate; keywords: "easing motion quick smooth"
            SafeCombo {
                implicitWidth: 200
                model: Ease.NAMES.map((n) => I.tr(n))
                currentIndex: win.cfg.motionCurve
                onActivated: (i) => win.cfg.motionCurve = i
            }
        }
    }
    Advanced {
        label: I.tr("Apps left out")
        summary: win.cfg.glideExclude
        enabled: win.cfg.tileAnimate
        Card {
            SettingRow {
                text: I.tr("Not animated"); key: "glideExclude"; keywords: "exclude krunner yakuake"
                desc: I.tr("Window classes KWin Manager Glide leaves alone, separated by commas.")
                TextField {
                    id: excludeField
                    implicitWidth: 220
                    readOnly: true          // typed in a popup: see TextEntryPopup.qml
                    text: win.cfg.glideExclude
                    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor
                            onClicked: excludeEntry.openOver(excludeField, excludeField.text) }
                }
                TextEntryPopup { id: excludeEntry
                        onEdited: (t) => win.cfg.glideExclude = page.apps(t) }
            }
        }
    }
    NoticeCard {
        visible: win.cfg.tileAnimate && !win.vm.glide.installed
        text: I.tr("KWin Manager Glide is not installed. Windows still glide in automatic tiling and swapping, but not when they snap.")
        action: win.vm.glide.storeUrl ? I.tr("Install Glide") : ""
        onTriggered: Qt.openUrlExternally(win.vm.glide.storeUrl)
    }
    NoticeCard {
        visible: win.cfg.tileAnimate && win.vm.glide.installed && !win.vm.glide.loaded
        text: I.tr("KWin Manager Glide is installed but switched off.")
        action: I.tr("Enable Effect")
        onTriggered: win.vm.glide.enable()
    }
    NoticeCard {
        visible: win.cfg.tileAnimate && win.vm.glide.loaded && win.vm.glide.kdeMaximize
        text: I.tr("KDE's own maximize effect jumps with windows of full height. KWin Manager Glide can animate maximizing instead.")
        action: I.tr("Let Glide animate maximizing")
        onTriggered: win.vm.glide.handOverMaximize()
    }
    RestoreButton { keys: ["windowGap", "edgeMargin", "restoreSize", "previewAccent", "tileAnimate",
            "tileAnimMs", "motionCurve", "glideExclude"] }
    // "KRunner, yakuake ," -> "krunner,yakuake"
    function apps(t) {
        return String(t).split(",").map((a) => a.trim().toLowerCase()).filter((a) => a).join(",");
    }
}
