import QtQuick
import QtQuick.Controls
import org.kde.plasma.core as PlasmaCore

// Typing in the settings editor. KWin gives keys only to popups of a script,
// not to its normal windows: a click on a text field opens this popup exactly
// over it, with a real input field. What is typed goes back as edited(text);
// Up, Down, Enter and Esc as key(code). A click beside it closes it.
// Needs `win` (the SettingsPage) in its context.
PlasmaCore.Dialog {
    id: tp
    signal edited(string text)
    signal key(int code)
    location: PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Types.NoBackground
    flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.Popup
    hideOnWindowDeactivate: true
    visible: false
    // over `item` (a TextField), starting with `text`
    function openOver(item, text) {
        const p = item.mapToGlobal(0, 0);
        field.width = item.width; field.height = item.height;
        field.leftPadding = item.leftPadding;
        field.text = text;
        x = Math.round(p.x); y = Math.round(p.y);
        visible = true;
        field.forceActiveFocus();
        field.cursorPosition = text.length;
    }
    TextField {
        id: field
        objectName: "entryField"
        selectByMouse: true
        color: win.ui.text
        placeholderTextColor: Qt.rgba(win.ui.text.r, win.ui.text.g, win.ui.text.b, 0.5)
        background: Rectangle {
            radius: 6
            color: win.ui.card
            border.width: 2
            border.color: win.ui.accent
        }
        onTextEdited: tp.edited(text)
        Keys.onPressed: (e) => {
            const k = e.key;
            if (k === Qt.Key_Escape || k === Qt.Key_Return || k === Qt.Key_Enter) {
                tp.key(k); tp.visible = false; e.accepted = true;
            } else if (k === Qt.Key_Up || k === Qt.Key_Down || k === Qt.Key_Tab) {
                tp.key(k); e.accepted = true;
            }
        }
    }
}
