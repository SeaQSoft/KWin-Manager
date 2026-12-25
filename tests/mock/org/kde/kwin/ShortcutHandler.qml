import QtQuick
import "../../../../../package/contents/code/keys.js" as K
// Mock: like KWin, registering a handler gives the action its default key in
// kglobalaccel unless that key is already taken.
QtObject {
    property string name; property string text; property string sequence
    signal activated()
    Component.onCompleted: Workspace.registerDefault(name, K.fromText(sequence))
}
