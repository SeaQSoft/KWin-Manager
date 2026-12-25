import QtQuick
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I
import "../../code/keys.js" as K

// Settings page: swap windows
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    readonly property bool on: win.cfg.swapEnabled
    readonly property bool drag: on && win.cfg.swapDrag
    PageTitle {
        page: "swap"; feature: "swapEnabled"
        title: I.tr("Swap Windows")
        subtitle: I.tr("Two windows trade places.")
    }
    // two windows: A is dropped onto B
    LiveDemo { kind: "swap"; vm: win.vm; active: page.on; opacity: page.on ? 1 : 0.45
            running: win.visible && page.StackLayout.isCurrentItem }
    Card {
        enabled: page.on
        SwitchRow { text: I.tr("Drag to swap"); key: "swapDrag"
                desc: I.tr("Drop a window onto another one.") }
        SwitchRow { text: I.tr("Highlight the other window"); key: "swapPreview"; indent: true
                enabled: page.drag; keywords: "preview" }
        LinkRow { text: I.tr("Animation"); target: "general"; indent: true
                value: win.cfg.tileAnimate ? win.cfg.tileAnimMs + " ms" : I.tr("Off")
                desc: I.tr("Shared with all features.") }
    }
    Card {
        title: I.tr("Overlap in Snapping Mode")
        enabled: page.drag
        SwitchRow { text: I.tr("Custom overlap"); key: "swapOwnDepth"; keywords: "sensitivity"
                desc: I.tr("Off: same as in Tiling mode.") }
        SliderRow { text: I.tr("Required overlap"); key: "swapDepth"; indent: true
                enabled: win.cfg.swapOwnDepth; from: 10; to: 90; step: 5; unit: "%"
                desc: I.tr("How much must be covered before windows swap.") }
        SwitchRow { text: I.tr("Hold to lay it over"); key: "swapHoldOff"
                desc: I.tr("Mode 1: keep a window over another one for a moment and it is laid on top instead of swapping.") }
        SliderRow { text: I.tr("Hold time"); key: "swapHoldMs"; indent: true
                enabled: win.cfg.swapHoldOff; from: 300; to: 2000; step: 50; unit: "ms"
                desc: I.tr("Let go quicker and the windows swap.") }
    }
    Card {
        title: I.tr("Shortcuts")
        enabled: page.on
        Repeater {
            model: K.ACTIONS.filter(function (a) { return K.SWAPS[a.id]; })
            delegate: SettingRow {
                required property var modelData
                text: I.tr(modelData.text)
                Repeater {
                    model: win.vm.shortcuts.keys[modelData.id] || []
                    delegate: KeyChip { required property int modelData; code: modelData }
                }
            }
        }
        LinkRow { text: I.tr("Edit shortcuts"); target: "shortcuts" }
    }
    RestoreButton { keys: win.vm.groupSwap }
}
