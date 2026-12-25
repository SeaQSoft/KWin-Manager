import QtQuick
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Settings page: screen edges
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    readonly property bool on: win.cfg.edgeEnabled
    PageTitle {
        page: "edges"; feature: "edgeEnabled"; side: "snap"
        title: I.tr("Screen Edges")
        subtitle: I.tr("Push a window to an edge or corner to place it.")
    }
    // what each edge does, drawn on a small monitor
    LiveDemo { kind: "edges"; vm: win.vm; active: page.on; running: win.visible &&
            page.StackLayout.isCurrentItem; opacity: page.on ? 1 : 0.45 }
    Card {
        enabled: page.on
        SwitchRow {
            text: I.tr("Fit around windows"); key: "edgeSmart"; keywords: "smart fill free"
            desc: I.tr("If a window sits at the bottom, the top edge gives the top half instead of maximizing. Halves and quarters also leave snapped windows uncovered.")
        }
        SwitchRow {
            text: I.tr("Hold to expand"); key: "edgeFill"
            desc: I.tr("A short push gives the half or quarter. Keep the window at the edge a moment longer and it grows up to the next window – the preview shows it.")
        }
        SliderRow { text: I.tr("Hold time"); key: "edgeFillDelay"; indent: true
                enabled: win.cfg.edgeFill; from: 200; to: 2000; step: 50; unit: "ms" }
        SwitchRow { text: I.tr("Show where the window lands"); key: "edgePreview"
                keywords: "preview outline" }
    }
    Card {
        title: "KDE"
        SwitchRow {
            text: I.tr("Pause KDE screen edges"); key: "kdeEdgesOff"
            keywords: "kwin system conflict tiling maximize"
            desc: I.tr("Avoids double reactions. Your KDE settings stay unchanged.")
        }
    }
    NoticeCard {
        visible: page.on && !win.cfg.kdeEdgesOff && (win.vm.kdeMaximizeTop || win.vm.kdeQuickTile)
        text: I.tr("KDE's own screen edge actions are still on, so two helpers react to the same drag. Turn off “Maximize” and “Tile” in System Settings → Window Management → Screen Edges.")
    }
    Advanced {
        summary: I.tr("Distance, delay, corner size")
        enabled: page.on
        Card {
            SliderRow { text: I.tr("Edge distance"); key: "edgeDistance"; from: 1; to: 40
                    unit: "px"; desc: I.tr("How close the cursor has to get to the edge.") }
            SliderRow { text: I.tr("Edge delay"); key: "edgeDelay"; from: 0; to: 600; step: 10
                    unit: "ms"; zero: I.tr("None")
                    desc: I.tr("How long to push before it reacts.") }
            SliderRow { text: I.tr("Corner size"); key: "edgeCornerSize"; from: 5; to: 40
                    unit: "%"; desc: I.tr("Part of each side that counts as corner.") }
        }
    }
    RestoreButton { keys: win.vm.groupEdges }
}
