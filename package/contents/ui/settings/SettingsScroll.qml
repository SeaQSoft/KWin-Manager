import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A settings page: scrolls, the content in a column of at most 700 px in the
// middle (wide windows get air at the sides, not long lines).
ScrollView {
    id: sv
    clip: true
    contentWidth: availableWidth
    default property alias content: col.data
    Item {
        width: sv.availableWidth
        implicitHeight: col.implicitHeight + 50
        ColumnLayout {
            id: col
            x: Math.max(24, (sv.availableWidth - 700) / 2)
            y: 18
            width: Math.min(700, sv.availableWidth - 48)
            spacing: 20
        }
    }
}
