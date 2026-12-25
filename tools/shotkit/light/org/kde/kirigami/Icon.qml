import QtQuick
// Stand-in for the screenshots (tools/screenshots.sh): drawn icons instead of Breeze.
Item {
    id: root
    property var source: ""
    property bool isMask: false
    property color color: "transparent"
    Image {
        anchors.fill: parent
        sourceSize: Qt.size(root.width * 2, root.height * 2)
        smooth: true
        source: String(root.source) === "" ? "" : Qt.resolvedUrl((root.isMask ? "icons/w-" : "icons/n-") + String(root.source) + ".svg")
    }
}
