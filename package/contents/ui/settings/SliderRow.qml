import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

// A setting with a slider and its value. With `key` it reads and writes that
// setting itself. zero: what 0 is called ("None", "Off", "All"), if anything.
// Needs `win` (the SettingsPage) in its context.
SettingRow {
    id: sr
    property real from: 0
    property real to: 100
    property real step: 1
    property real value: key !== "" ? Number(win.cfg[key]) : 0
    property string unit: ""
    property string zero: ""
    signal moved(real v)
    AccentSlider {
        id: sl
        implicitWidth: 190
        from: sr.from; to: sr.to; stepSize: sr.step
        snapMode: Slider.SnapAlways
        value: sr.value
        onMoved: { if (sr.key !== "") win.cfg[sr.key] = Math.round(value); sr.moved(value); }
    }
    Label {
        text: Math.round(sl.value) === 0 && sr.zero !== "" ? sr.zero
                : Math.round(sl.value) + (sr.unit !== "" ? " " + sr.unit : "")
        Layout.minimumWidth: 58
        horizontalAlignment: Text.AlignRight
        font.features: { "tnum": 1 }
    }
}
