import QtQuick

// What is known about the drag or resize going on right now. Written only by
// DragMachine.qml (the owner); the features (magnet, edges, snap bar,
// swapping) read it. Empty (null) while nothing is dragged.
QtObject {
    property var dragWin: null
    property var dragStartSize: null         // { w, h } of the window when the drag began
    property var dragOrig: null              // its rect before the drag
    property var dragRect: null              // where it is shown right now (after the magnet)
    property var dragSnapRec: null           // its "snapped" record, if it had one
    property bool dragTiled: false           // it is tiled automatically
    property var dragStartPos: null          // cursor when the drag began
    property var dragStartOutput: null       // screen the drag began on
    property var resizeWin: null
    property var resizeStart: null
    property var resizeLast: null            // last rect KWin reported while resizing
}
