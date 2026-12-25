import QtQuick
import QtQuick.Window
// Strict like the real PlasmaCore.Dialog: exactly one visual main item.
Window {
    enum WindowType { Normal, Dock, DialogType, PopupMenu, Tooltip, Notification, OnScreenDisplay }
    property int location
    property int type
    property int backgroundHints
    property bool hideOnWindowDeactivate
    property bool outputOnly
    default property Item mainItem
    onMainItemChanged: if (mainItem) mainItem.parent = contentItem
    color: "transparent"
    transientParent: null
    width: mainItem ? mainItem.width : 100
    height: mainItem ? mainItem.height : 100
}
