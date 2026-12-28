import QtQuick
import "../../code/color.js" as C

// The colors: the snap bar's (follow the user's choice) and the editor's
// (always the system's). EditorModel and OverlayWindow read them directly.
QtObject {
    required property SettingsStore settings
    readonly property SystemPalette system: SystemPalette { id: sysPal;
            colorGroup: SystemPalette.Active }

    // Colors of the snap bar. These follow the user's choice (system/light/dark
    // and the accent picker).
    readonly property QtObject bar: QtObject {
        id: theme
        readonly property bool systemMode: settings.themeMode === 0
        readonly property bool dark: settings.themeMode === 2 ||
                (systemMode && C.luma(sysPal.window) < 0.5)
        readonly property color accent: settings.useSystemAccent ? sysPal.highlight :
                settings.customAccent
        readonly property color barBg: systemMode ? sysPal.window : (dark ? "#2c2c2c" : "#f3f3f3")
        readonly property color barBorder: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08)
        readonly property color text: systemMode ? sysPal.windowText :
                (dark ? "#ffffff" : "#1a1a1a")
        readonly property color zone: systemMode ?
                C.mix(sysPal.window, sysPal.windowText, dark ? 0.12 : 0.09)
                                                 : (dark ? "#454545" : "#e0e0e0")
        readonly property color zoneBorder: dark ? Qt.rgba(1, 1, 1, 0.34) : Qt.rgba(0, 0, 0, 0.34)
    }

    // Colors of the settings window. Always taken from the system,
    // regardless of what the snap bar uses.
    readonly property QtObject ui: QtObject {
        id: uiColors
        readonly property bool dark: C.luma(sysPal.window) < 0.5
        readonly property color window: sysPal.window
        readonly property color text: sysPal.windowText
        readonly property color accent: sysPal.highlight
        readonly property color accentText: sysPal.highlightedText
        readonly property color negative: "#da4453"           // Breeze's negative text color
        readonly property color card: Qt.tint(sysPal.window,
                Qt.rgba(sysPal.windowText.r, sysPal.windowText.g, sysPal.windowText.b, 0.045))
        readonly property color sidebar: Qt.tint(sysPal.window,
                Qt.rgba(sysPal.windowText.r, sysPal.windowText.g, sysPal.windowText.b, 0.025))
        readonly property color line: Qt.rgba(sysPal.windowText.r, sysPal.windowText.g,
                sysPal.windowText.b, 0.12)
        readonly property color zone: C.mix(sysPal.window, sysPal.windowText, dark ? 0.30 : 0.20)
        readonly property color zoneBorder: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.10)
    }
}
