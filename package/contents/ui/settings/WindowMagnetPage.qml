import QtQuick
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Settings page: window magnet and linked resizing
// Needs `win` (the SettingsPage) in its context.
SettingsScroll {
    id: page
    readonly property bool on: win.cfg.magnetEnabled
    readonly property bool linked: win.cfg.stickyEnabled
    PageTitle {
        page: "magnet"; feature: "magnetEnabled"
        title: I.tr("Window Magnet")
        subtitle: I.tr("Windows stick to each other and to the screen.")
    }
    // windows sticking together, shared edges moving together
    LiveDemo { kind: "magnet"; vm: win.vm; active: page.on; opacity: page.on ? 1 : 0.45
            running: win.visible && page.StackLayout.isCurrentItem }
    Card {
        title: I.tr("Stick To")
        enabled: page.on
        SwitchRow { text: I.tr("Other windows"); key: "magnetWindows"; keywords: "stick" }
        SwitchRow { text: I.tr("Keep window gap"); key: "magnetGap"; indent: true
                enabled: win.cfg.magnetWindows
                desc: I.tr("Uses the gap from General: %1 px.", win.cfg.windowGap) }
        SwitchRow { text: I.tr("Screen edges"); key: "magnetScreen"; keywords: "stick" }
        SwitchRow { text: I.tr("Corners"); key: "magnetCorners"; indent: true
                enabled: win.cfg.magnetScreen; keywords: "stick screen"
                desc: I.tr("Off: a window sticks to one screen edge at a time and is never pulled into a corner.") }
        SwitchRow { text: I.tr("Also while resizing"); key: "magnetResize"; keywords: "stick" }
    }
    Card {
        title: I.tr("Strength")
        enabled: page.on
        SliderRow { text: I.tr("Snap distance"); key: "magnetDistance"; from: 2; to: 64; unit: "px"
                desc: I.tr("How close an edge must be to stick.") }
        SliderRow { text: I.tr("Overlap resistance"); key: "magnetResist"; from: 0; to: 200
                step: 4; unit: "px"; zero: I.tr("Off")
                desc: I.tr("Stops a window before it covers another.") }
    }
    Card {
        title: I.tr("Linked Resizing")
        foot: I.tr("Works even when Window Magnet is off.")
        SwitchRow { text: I.tr("Resize touching windows together"); key: "stickyEnabled"
                keywords: "sticky edges neighbors neighbours"
                desc: I.tr("When you resize a window, windows that touch it move their shared edge along – nothing overlaps, no gap opens.") }
        SwitchRow { text: I.tr("Fully in sync"); key: "stickySync"; indent: true
                enabled: page.linked; keywords: "kwin tiles synchronous"
                desc: I.tr("KWin moves the touching windows itself, in the same frame. Works for snapped windows when the outer margin is half the gap; otherwise the neighbours follow as before.") }
        SwitchRow { text: I.tr("Keep edges aligned"); key: "stickyAligned"; indent: true
                enabled: page.linked
                desc: I.tr("Windows above each other keep their left and right edges together, windows side by side their top and bottom edges.") }
        SwitchRow { text: I.tr("Shake to release"); key: "stickyShake"; indent: true
                enabled: page.linked
                desc: I.tr("Shake the mouse to resize only one window.") }
        SwitchRow { text: I.tr("Fade other windows"); key: "stickyDim"; indent: true
                enabled: page.linked; keywords: "dim transparent"
                desc: I.tr("While resizing, windows that do not follow are shown transparent.") }
    }
    Card {
        title: "KDE"
        SwitchRow {
            text: I.tr("Pause KDE window snapping"); key: "kdeSnapOff"; enabled: page.on
            keywords: "kwin system conflict"
            desc: I.tr("Avoids double reactions. Your KDE settings stay unchanged.")
        }
    }
    NoticeCard {
        visible: page.on && !win.cfg.kdeSnapOff &&
                (win.vm.kdeWindowSnap > 0 || win.vm.kdeBorderSnap > 0)
        text: I.tr("KDE's own window snapping is on as well. For one consistent feel, set its snap zones to “None” in System Settings → Window Management → Window Behavior → Movement.")
    }
    RestoreButton { keys: win.vm.groupMagnet }
}
