import QtQuick
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Settings page: automatic tiling
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    readonly property bool on: win.cfg.tileEnabled
    PageTitle {
        page: "tiling"; feature: "tileEnabled"; side: "tile"
        title: I.tr("Tiling")
        subtitle: I.tr("Every window gets its place automatically.")
    }
    // the chosen layout with four windows
    LiveDemo { kind: "tiling"; vm: win.vm; active: page.on; opacity: page.on ? 1 : 0.45
            running: win.visible && page.StackLayout.isCurrentItem }
    Card {
        title: I.tr("Layout")
        enabled: page.on
        Flow {
            objectName: "tileLayouts"
            Layout.fillWidth: true
            Layout.topMargin: 6; Layout.bottomMargin: 6
            spacing: 8
            Repeater {
                model: win.vm.tiling.layoutChoices.filter((l) => !l.own)
                delegate: LayoutChoice { required property var modelData; choice: modelData }
            }
        }
    }
    Advanced {
        id: own
        label: I.tr("Your Layouts")
        summary: win.vm.tiling.layoutChoices.filter((l) => l.own).length
        open: String(win.cfg.tileLayout).indexOf("zones:") === 0
        enabled: page.on
        Card {
            foot: I.tr("Window 1 gets zone 1 and so on; more windows share the last zone. With fewer windows than zones “Main and stack” is used, so no holes appear.")
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 6; Layout.bottomMargin: 6
                spacing: 8
                Repeater {
                    model: win.vm.tiling.layoutChoices.filter((l) => l.own)
                    delegate: LayoutChoice { required property var modelData; choice: modelData }
                }
            }
            LinkRow { text: I.tr("Edit layouts"); target: "layouts" }
        }
    }
    Card {
        title: I.tr("Main Window")
        enabled: page.on
        SliderRow { text: I.tr("Main size"); key: "tileRatio"; from: 20; to: 80; unit: "%"
                keywords: "area ratio"
                desc: I.tr("Also changes when you resize the main window by hand.") }
        SliderRow { text: I.tr("Main windows"); key: "tileMasters"; from: 1; to: 4
                keywords: "masters"; desc: I.tr("For “Main and stack”.") }
        SettingRow {
            text: I.tr("Main side"); key: "tileFlip"; keywords: "mirror flip right"
            Segmented {
                options: [I.tr("Left"), I.tr("Right")]
                current: win.cfg.tileFlip ? 1 : 0
                onPicked: (i) => win.cfg.tileFlip = i === 1
            }
        }
        SettingRow {
            text: I.tr("New windows"); key: "tileInsert"
            SafeCombo {
                implicitWidth: 230
                model: [I.tr("Join at the end"), I.tr("Take the main place"),
                        I.tr("Next to the active window")]
                currentIndex: win.cfg.tileInsert
                onActivated: (i) => win.cfg.tileInsert = i
            }
        }
    }
    FloatingAppsCard { enabled: page.on }
    Advanced {
        summary: I.tr("Layout rules, single window, experimental")
        enabled: page.on
        TilingRulesCard {}
        Card {
            title: I.tr("Single Window")
            SliderRow { text: I.tr("Width"); key: "tileSingleWidth"; from: 40; to: 100
                    unit: "%"
                    keywords: "single lone wide"
                    desc: I.tr("Less than 100 % keeps a lone window centered – nice on wide screens.") }
            SwitchRow { text: I.tr("No outer margin"); key: "tileSingleNoGap"
                    keywords: "gap single"
                    desc: I.tr("A lone window uses the whole screen, even when a margin is set.") }
        }
        Card {
            title: I.tr("Experimental")
            SwitchRow {
                text: I.tr("Use KWin's own tiles (experimental)"); key: "tileKwinTiles"
                desc: I.tr("KWin moves the neighbours itself when you drag an edge – in sync. The gap is the same at the screen edges, windows do not glide. Your own tile layout (Meta+T) comes back when tiling stops. \"One at a time\" and a narrower single window keep the old way.")
            }
        }
    }
    RestoreButton { keys: win.vm.groupTiling }
}
