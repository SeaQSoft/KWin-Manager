import QtQuick

// The colored square with a white symbol in front of a page or feature.
Rectangle {
    id: tl
    property string iconName
    property int size: 22
    width: size; height: size
    radius: Math.round(size * 0.26)
    ThemeIconLoader { anchors.centerIn: parent; name: tl.iconName; mask: true
            size: Math.round(tl.size * (tl.size > 30 ? 0.56 : 0.64)) }
}
