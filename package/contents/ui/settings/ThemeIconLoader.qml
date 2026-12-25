import QtQuick

// A theme icon (loaded on demand, so the pages work without Kirigami too).
// mask: drawn in one color (`color`), like the icons on the colored tiles.
Item {
    id: til
    property string name
    property int size: 16
    property bool mask: false
    property color color: "white"
    implicitWidth: size; implicitHeight: size
    Loader {
        anchors.fill: parent
        source: "../ThemeIcon.qml"
        onLoaded: {
            item.name = Qt.binding(() => til.name);
            item.width = Qt.binding(() => til.size); item.height = Qt.binding(() => til.size);
            if (til.mask) { item.isMask = true; item.color = Qt.binding(() => til.color); }
        }
    }
}
