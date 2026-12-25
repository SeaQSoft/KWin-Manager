import QtQuick
import ".."
import org.kde.kwin

// What makes the windows be arranged anew: a tiling setting changed, another
// desktop, activity or screen layout. Also remembers the last tiled window
// that had the focus. `tiler` is Tiler.qml.
QtObject {
    required property Tiler tiler

    property Connections settingsWatch: Connections {
        target: tiler.cfg
        function onTileLayoutChanged() { tiler.schedule(); }
        function onTileRatioChanged() { tiler.schedule(); }
        function onTileMastersChanged() { tiler.schedule(); }
        function onTileFlipChanged() { tiler.schedule(); }
        function onTileSingleWidthChanged() { tiler.schedule(); }
        function onTileSingleNoGapChanged() { tiler.schedule(); }
        function onTileRulesOnChanged() { tiler.schedule(); }
        function onTileRulesChanged() { tiler.schedule(); }
        function onTileFloatAppsChanged() { tiler.schedule(); }
        function onWindowGapChanged() { tiler.schedule(); }
        function onEdgeMarginChanged() { tiler.schedule(); }
        function onLayoutsJsonChanged() { tiler.schedule(); }
    }
    property Connections workspaceWatch: Connections {
        target: Workspace
        function onCurrentDesktopChanged() { tiler.schedule(); }
        function onCurrentActivityChanged() { tiler.schedule(); }
        function onScreensChanged() { tiler.kwin.retry(); tiler.schedule(); }
        function onWindowActivated(w) { tiler.noteActive(w); }
    }
}
