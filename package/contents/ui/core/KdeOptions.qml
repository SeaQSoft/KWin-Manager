import QtQuick
import org.kde.kwin
import "../../code/debug.js" as D

// Pauses KDE's own edge tiling and snap zones while this script does the job and
// puts them back when it stops.

Item {
    visible: false
    id: kde
    required property SettingsStore settings
    required property KwinConfig kwinrc
    // which features run right now (bound from App.qml)
    property bool snapOn: false
    property bool edgeOn: false
    property bool tilingMode: false
    // a mode switch (also tiling on/off) changes what KDE's own helpers may do
    onSnapOnChanged: applyKdeOverrides()
    onEdgeOnChanged: applyKdeOverrides()
    onTilingModeChanged: applyKdeOverrides()
    // KDE's own drag helpers as set in kwinrc (the editor points them out)
    property bool kdeMaximizeTop: true
    property bool kdeQuickTile: true
    property int kdeWindowSnap: 10
    property int kdeBorderSnap: 10

    // ---------------------------------------- KDE's own edge tiling and snapping
    // KWin's Options can be changed at runtime without touching kwinrc. While
    // this script runs, KDE's quick tiling (with its outline) and its snap
    // zones are paused; switched off, unloaded or removed, KDE's own values
    // are back - KWin reads them from kwinrc again at the next start anyway.
    property var kdeSaved: null
    property bool kdeApplying: false
    function kdeWanted() {
        const edges = settings.kdeEdgesOff && (snapOn || edgeOn || tilingMode);
        const snap = settings.kdeSnapOff && settings.magnetEnabled;
        return {
            max: edges ? false : kdeSaved.max,
            tile: edges ? false : kdeSaved.tile,
            win: snap ? 0 : kdeSaved.win,
            border: snap ? 0 : kdeSaved.border,
            center: snap ? 0 : kdeSaved.center
        };
    }
    property bool optionsMissingTold: false
    function applyKdeOverrides() {
        if (typeof Options === "undefined" || !Options) {
            if (!optionsMissingTold) D.error("options", "KWin's Options not reachable: KDE's own " +
                    "edge tiling and snap zones stay as they are", null);
            optionsMissingTold = true;
            return;
        }
        try {
            if (!kdeSaved) kdeSaved = {
                max: Options.electricBorderMaximize, tile: Options.electricBorderTiling,
                win: Options.windowSnapZone, border: Options.borderSnapZone,
                        center: Options.centerSnapZone
            };
            const v = kdeWanted();
            kdeApplying = true;
            if (Options.electricBorderMaximize !== v.max) Options.electricBorderMaximize = v.max;
            if (Options.electricBorderTiling !== v.tile) Options.electricBorderTiling = v.tile;
            if (Options.windowSnapZone !== v.win) Options.windowSnapZone = v.win;
            if (Options.borderSnapZone !== v.border) Options.borderSnapZone = v.border;
            if (Options.centerSnapZone !== v.center) Options.centerSnapZone = v.center;
        } catch (e) {
            D.error("options", "could not change KDE's options", e);
        }
        kdeApplying = false;
    }
    function restoreKdeOptions() {
        if (!kdeSaved || typeof Options === "undefined" || !Options) return;
        try {
            kdeApplying = true;
            Options.electricBorderMaximize = kdeSaved.max;
            Options.electricBorderTiling = kdeSaved.tile;
            Options.windowSnapZone = kdeSaved.win;
            Options.borderSnapZone = kdeSaved.border;
            Options.centerSnapZone = kdeSaved.center;
        } catch (e) { D.error("options", "KDE's own options not given back", e); }
        kdeApplying = false;
    }
    // KWin reloaded its settings (e.g. changed in System Settings): those are
    // the user's real values now, keep them and pause them again
    Timer {
        id: kdeReapply
        interval: 200                 // KWin writes its settings in several steps
        onTriggered: {
            if (kde.kdeSaved && typeof Options !== "undefined" && Options) {
                const v = kde.kdeWanted();
                if (Options.electricBorderMaximize !== v.max)
                    kde.kdeSaved.max = Options.electricBorderMaximize;
                if (Options.electricBorderTiling !== v.tile)
                    kde.kdeSaved.tile = Options.electricBorderTiling;
                if (Options.windowSnapZone !== v.win)
                    kde.kdeSaved.win = Options.windowSnapZone;
                if (Options.borderSnapZone !== v.border)
                    kde.kdeSaved.border = Options.borderSnapZone;
                if (Options.centerSnapZone !== v.center)
                    kde.kdeSaved.center = Options.centerSnapZone;
            }
            kde.applyKdeOverrides();
        }
    }
    Connections {
        target: typeof Options !== "undefined" ? Options : null
        ignoreUnknownSignals: true
        function onElectricBorderMaximizeChanged() { if (!kde.kdeApplying) kdeReapply.restart(); }
        function onElectricBorderTilingChanged() { if (!kde.kdeApplying) kdeReapply.restart(); }
        function onWindowSnapZoneChanged() { if (!kde.kdeApplying) kdeReapply.restart(); }
        function onBorderSnapZoneChanged() { if (!kde.kdeApplying) kdeReapply.restart(); }
        function onCenterSnapZoneChanged() { if (!kde.kdeApplying) kdeReapply.restart(); }
    }
    Connections {
        target: settings
        function onKdeEdgesOffChanged() { kde.applyKdeOverrides(); }
        function onKdeSnapOffChanged() { kde.applyKdeOverrides(); }
        function onSnapEnabledChanged() { kde.applyKdeOverrides(); }
        function onEdgeEnabledChanged() { kde.applyKdeOverrides(); }
        function onMagnetEnabledChanged() { kde.applyKdeOverrides(); }
    }
    function readKdeOptions() {
        kwinrc.sync();
        const yes = function (v) { return String(v).toLowerCase() !== "false"; };
        kdeMaximizeTop = yes(kwinrc.read("Windows/ElectricBorderMaximize", "true"));
        kdeQuickTile = yes(kwinrc.read("Windows/ElectricBorderTiling", "true"));
        kdeWindowSnap = parseInt(kwinrc.read("Windows/WindowSnapZone", "10")) || 0;
        kdeBorderSnap = parseInt(kwinrc.read("Windows/BorderSnapZone", "10")) || 0;
    }
    // the script stops: KDE's own options back as they were
    Component.onDestruction: restoreKdeOptions()
}
