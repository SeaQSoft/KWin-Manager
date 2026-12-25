import QtQuick

// Which features run right now. Snapping (bar + edges) and automatic tiling
// get in each other's way, so they are two modes:
//   mode 1: snap bar + screen edges (+ magnet, keys, swapping)
//   mode 2: automatic tiling (+ magnet for floating windows, keys, swapping)
// With tiling switched off there is only mode 1; with snap bar and screen
// edges both off there is only mode 2.
QtObject {
    required property SettingsStore settings
    readonly property bool snapFeatures: settings.snapEnabled || settings.edgeEnabled
    readonly property bool modesAvailable: settings.tileEnabled && snapFeatures
    readonly property bool tilingMode: settings.tileEnabled && (settings.tileMode || !snapFeatures)
    readonly property bool snapOn: settings.snapEnabled && !tilingMode
    readonly property bool edgeOn: settings.edgeEnabled && !tilingMode
}
