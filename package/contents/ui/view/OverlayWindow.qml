import QtQuick
import org.kde.plasma.core as PlasmaCore
import ".."
import "../core"
import "../../code/constants.js" as C
import "../../code/geometry.js" as G

// The see-through window over the screen: preview box and snap bar. It
// follows the controllers' state and animates the bar itself.
PlasmaCore.Dialog {
    id: overlay
    required property SnapBarController bar   // the bar: state, layouts, hovered zone
    required property PreviewState preview    // the preview box
    required property ScreenState screen      // where
    required property SettingsStore settings
    required property Modes modes
    required property ColorScheme colors
    title: C.OVERLAY_TITLE
    location: PlasmaCore.Types.Desktop
    type: PlasmaCore.Dialog.OnScreenDisplay
    backgroundHints: PlasmaCore.Types.NoBackground
    flags: Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.Popup
    // shown and hidden only by us: another popup (the Window Picker) closing
    // must not take the preview away in the middle of a drag
    hideOnWindowDeactivate: false
    outputOnly: true
    visible: false

    // ---------------------------------------------------- opening, closing
    function place() {
        const g = screen.overlayGeo;
        x = g.x; y = g.y; width = g.width; height = g.height;
    }
    // ------------------------------------------------------- bar animation
    // Driven by hand instead of Behaviors: a Behavior reads its duration and
    // curve from bindings that change at the same moment as the target value,
    // so it could pick the slide-in values for a slide-out.
    readonly property real barShownY: screen.areaGeo.y - screen.scrGeo.y +
            settings.slideDistance
    readonly property real barHiddenY: -snapBar.fullH - 30
    function animateBar(show) {
        slideAnim.stop();
        fadeAnim.stop();
        slideAnim.from = snapBar.y;
        slideAnim.to = show ? barShownY : barHiddenY;
        slideAnim.duration = Math.max(0, show ? settings.slideInDuration :
                settings.slideOutDuration);
        slideAnim.easing.type = show ? bar.easingType : bar.easingOutType;
        fadeAnim.from = snapBar.opacity;
        fadeAnim.to = (show || !settings.fadeEnabled) ? 1 : 0;
        fadeAnim.duration = show ? Math.round(settings.slideInDuration * 0.6) :
                settings.slideOutDuration;
        slideAnim.start();
        fadeAnim.start();
    }
    // keep the bar in place when the panel layout or the screen changes
    onBarShownYChanged: if (bar.barShown && !slideAnim.running) snapBar.y = barShownY

    Item {
        width: screen.overlayGeo.width
        height: screen.overlayGeo.height
        // (a Dialog only takes items: the connections live in its content)
        Connections {
            target: overlay.bar
            function onOverlayOpening() {
                overlay.place();
                if (!overlay.bar.barShown) {
                    snapBar.y = overlay.barHiddenY;
                    snapBar.opacity = overlay.settings.fadeEnabled ? 0 : 1;
                }
                overlay.visible = true;
            }
            function onOverlayClosing() { overlay.visible = false; }
            function onBarShownChanged() { overlay.animateBar(overlay.bar.barShown); }
        }
        // the overlay follows the cursor to another screen
        Connections {
            target: overlay.screen
            function onScrGeoChanged() { if (overlay.visible) overlay.place(); }
        }

        // The overlay covers only the screen in use and moves along with the
        // cursor. Everything in it is relative to that screen: on a screen
        // change it jumps by a whole screen - that jump is never animated
        // (`jumping`, set before scrGeo changes). A target left on the other
        // screen simply lies outside the window.
        Item {
            id: screenItem
            anchors.fill: parent
            clip: true
            property bool jumping: false
            Connections {
                target: overlay.screen
                function onScreenChanging() {
                    screenItem.jumping = true;          // (and a glide already running stops)
                    moveX.stop(); moveY.stop(); sizeW.stop(); sizeH.stop();
                    Qt.callLater(function () { screenItem.jumping = false; });
                }
            }
            readonly property var box: G.relativeTo(overlay.preview.rect, overlay.screen.scrGeo)

            Rectangle {
                id: previewBox
                objectName: "previewBox"
                x: screenItem.box.x
                y: screenItem.box.y
                width: screenItem.box.width
                height: screenItem.box.height
                radius: 8
                // accent colored, or neutral when the user turned the accent off
                readonly property color tint: settings.previewAccent ? colors.bar.accent :
                        (colors.bar.dark ? "#ffffff" : "#202020")
                color: Qt.rgba(tint.r, tint.g, tint.b, settings.previewAccent ? 0.22 : 0.14)
                border.width: 2
                border.color: Qt.rgba(tint.r, tint.g, tint.b, settings.previewAccent ? 0.85 :
                        0.45)
                opacity: overlay.preview.visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
                Behavior on x      { enabled: previewBox.opacity > 0.05 && !screenItem.jumping;
                        NumberAnimation { id: moveX; duration: 140; easing.type: Easing.OutCubic } }
                Behavior on y      { enabled: previewBox.opacity > 0.05 && !screenItem.jumping;
                        NumberAnimation { id: moveY; duration: 140; easing.type: Easing.OutCubic } }
                Behavior on width  { enabled: previewBox.opacity > 0.05 && !screenItem.jumping;
                        NumberAnimation { id: sizeW; duration: 140; easing.type: Easing.OutCubic } }
                Behavior on height { enabled: previewBox.opacity > 0.05 && !screenItem.jumping;
                        NumberAnimation { id: sizeH; duration: 140; easing.type: Easing.OutCubic } }
            }

            SnapBar {
                id: snapBar
                objectName: "snapBar"
                layouts: bar.barLayouts
                theme: colors.bar
                uiScale: settings.barScale / 100
                thumbW: settings.thumbWidth
                aspect: screen.aspect
                perRow: settings.perRow
                cornerR: settings.cornerRadius
                bgOpacity: settings.barOpacity / 100
                hoverLayout: bar.hoverLayout
                hoverZone: bar.hoverZone
                showName: settings.showLayoutName
                expanded: bar.barExpanded
                animDuration: settings.slideInDuration
                easingType: bar.easingType
                x: Math.round((screenItem.width - width) / 2)
                y: -200
                opacity: 0
                // in mode 2 (tiling) the bar never shows, not even its edge
                visible: modes.snapOn || bar.demoMode
            }
            // where the sliding bar is drawn: the controller finds zones there
            Binding { target: overlay.bar; property: "drawnShift"
                      value: snapBar.y - overlay.barShownY }

            NumberAnimation { id: slideAnim; target: snapBar; property: "y" }
            NumberAnimation { id: fadeAnim; target: snapBar; property: "opacity" }
        }
    }
}
