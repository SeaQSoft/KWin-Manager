import QtQuick
import "../../code/debug.js" as D
import org.kde.plasma.core as PlasmaCore
import ".."
import "../../code/i18n.js" as I

// The settings editor window (its page is SettingsPage.qml).
PlasmaCore.Dialog {
    id: dlg
    required property EditorModel vm
    property alias host: editorHost
    title: I.tr("KWin Manager – Settings editor")
    location: PlasmaCore.Types.Floating
    type: PlasmaCore.Dialog.Normal
    backgroundHints: PlasmaCore.Types.NoBackground
    // no "stay on top": the editor stacks like every other window
    flags: Qt.FramelessWindowHint
    hideOnWindowDeactivate: false
    visible: false

    Item {
        width: vm.editor.dlgW
        height: vm.editor.dlgH

        // system colors for every control in the editor (see SystemColors.qml);
        // if Kirigami is missing the page simply stays where it is
        id: editorHost
        Component {
            id: pageComponent
            SettingsPage {
                anchors.fill: parent
                vm: dlg.vm
                framed: true
                onCloseRequested: dlg.vm.editor.closeSettings()
            }
        }
        // the page is created inside the color box, so every control
        // picks up the colors from the start. Only on the first opening:
        // nobody pays for the editor who never opens it.
        property bool wanted: false
        Connections {
            target: dlg
            function onVisibleChanged() {
                if (dlg.visible) editorHost.wanted = true;
                else if (dlg.vm.settings.movedNotice) {     // seen once is enough
                    dlg.vm.settings.movedNotice = false;
                    dlg.vm.settings.save();
                }
            }
        }
        Loader {
            id: colorBox
            anchors.fill: parent
            active: editorHost.wanted
            source: "../SystemColors.qml"
            onLoaded: { item.vm = dlg.vm; pageComponent.createObject(item, { vm: dlg.vm }); }
            onStatusChanged: if (status === Loader.Error) {
                D.error("editor", "Kirigami not found, controls use the Qt palette only", null);
                pageComponent.createObject(editorHost, { vm: dlg.vm });
            }
        }
    }
}
