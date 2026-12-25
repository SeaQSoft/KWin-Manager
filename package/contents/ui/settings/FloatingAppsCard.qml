import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."
import "../../code/i18n.js" as I

// Card on the tiling page: applications that are never tiled.
// Needs `win` (the SettingsPage) in its context.
Card {
    title: I.tr("Always floating")
    Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        opacity: 0.8
        text: I.tr("These applications are never arranged and keep their own place. Dialogs always float.")
    }
    // the chosen apps as chips (no typing: KWin's own windows get no keyboard)
    Flow {
        id: floatFlow
        Layout.fillWidth: true
        spacing: 8
        readonly property var apps: String(win.cfg.tileFloatApps ||
                "").split(/[,\s]+/).filter(function (s) { return s !== ""; })
        Label { visible: floatFlow.apps.length === 0; text: I.tr("None yet."); opacity: 0.6 }
        Repeater {
            model: floatFlow.apps
            delegate: Rectangle {
                required property string modelData
                height: 30; radius: 15
                width: chipRow.implicitWidth + 22
                color: Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.16)
                border.width: 1
                border.color: Qt.rgba(win.ui.accent.r, win.ui.accent.g, win.ui.accent.b, 0.55)
                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 6
                    Label { text: modelData; anchors.verticalCenter: parent.verticalCenter }
                    Label {
                        text: "✕"; opacity: chipX.containsMouse ? 1 : 0.6
                        anchors.verticalCenter: parent.verticalCenter
                        MouseArea {
                            id: chipX
                            anchors.fill: parent; anchors.margins: -6
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: win.cfg.tileFloatApps = floatFlow.apps
                                    .filter(function (a) { return a !== modelData; }).join(", ")
                        }
                    }
                }
            }
        }
    }
    SettingRow {
        text: I.tr("Add an open application")
        desc: I.tr("Open the application first, then pick it here.")
        SafeCombo {
            id: appPick
            objectName: "floatAppPick"
            implicitWidth: 260
            property var apps: []
            model: apps
            displayText: apps.length ? I.tr("Choose…") : I.tr("No other window open")
            function notChosen() {
                return win.vm.openAppClasses()
                        .filter(function (c) { return floatFlow.apps.indexOf(c) < 0; });
            }
            popup.onAboutToShow: apps = notChosen()
            Component.onCompleted: apps = notChosen()
            onActivated: (i) => {
                const add = apps[i];
                if (add) win.cfg.tileFloatApps = floatFlow.apps.concat([add]).join(", ");
                apps = win.vm.openAppClasses().filter(function (c) { return c !== add &&
                        floatFlow.apps.indexOf(c) < 0; });
            }
        }
    }
}
