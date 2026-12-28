import QtQuick
import org.kde.kwin
import "../../code/debug.js" as D
import "../../code/constants.js" as C

// KWin Manager Glide is a second package: a KWin effect that lets windows
// glide and resize in the compositor. This part only asks KWin about it and
// passes on the Motion settings (General page). It never switches an effect on
// or off by itself: enable() and handOverMaximize() run only when the user
// presses the button for it in the editor.
QtObject {
    id: glide
    required property SettingsStore settings
    readonly property string effectId: "kwinmanager_glide"

    // the store page opened by "Install Glide" (KDE registers no program for
    // kns:// links, so it is the web page); empty = no button
    property string storeId: C.GLIDE_STORE_ID
    readonly property string storeUrl: storeId ? "https://store.kde.org/p/" + storeId : ""
    property bool installed: false        // KWin knows the effect
    property bool loaded: false           // it runs right now
    property bool kdeMaximize: false      // KDE's own maximize effect runs
    // windows glide in the compositor: the script does not animate them itself
    readonly property bool active: loaded && settings.tileAnimate

    property PlasmaScript plasma: PlasmaScript {}
    // one DBusCall per question, so the answers never mix up
    function effectsCall(method, then) {
        return Qt.createQmlObject('import org.kde.kwin; DBusCall { ' +
                'service: "org.kde.KWin"; path: "/Effects"; ' +
                'dbusInterface: "org.kde.kwin.Effects"; method: "' + method + '" }',
                glide, "GlideLink." + method);
    }
    property var askSupported: effectsCall("isEffectSupported")
    property var askLoaded: effectsCall("isEffectLoaded")
    property var askKdeMax: effectsCall("isEffectLoaded")
    property var doLoad: effectsCall("loadEffect")
    property var doUnload: effectsCall("unloadEffect")
    property var doReconfigure: effectsCall("reconfigureEffect")
    Component.onCompleted: {
        askSupported.finished.connect(function (r) { glide.installed = glide.first(r); });
        askLoaded.finished.connect(function (r) { glide.loaded = glide.first(r); });
        askKdeMax.finished.connect(function (r) { glide.kdeMaximize = glide.first(r); });
        doLoad.finished.connect(function () { glide.refresh(); });
        doUnload.finished.connect(function () { glide.refresh(); });
        refresh();
    }
    function first(r) { return !!(r && r.length && r[0]); }
    function send(c, args) {
        try { c.arguments = args; c.call(); } catch (e) { D.error("glide", "KWin not asked", e); }
    }
    // what runs right now (start, and while the General page is shown)
    function refresh() {
        send(askSupported, [effectId]);
        send(askLoaded, [effectId]);
        send(askKdeMax, ["maximize"]);
    }

    // the user pressed "Enable Effect": on in kwinrc (through KConfig) and now
    function enable() {
        writePlugin(effectId, true);
        send(doLoad, [effectId]);
    }
    // KDE's own maximize effect jumps for windows of full height: the user
    // can let Glide animate maximizing instead (button in the editor)
    function handOverMaximize() {
        writePlugin("maximize", false);
        send(doUnload, ["maximize"]);
    }
    function writePlugin(id, on) {
        plasma.run("var c = ConfigFile('kwinrc'); c.group = 'Plugins'; c.writeEntry(" +
                JSON.stringify(id + "Enabled") + ", " +
                JSON.stringify(on ? "true" : "false") + ");");
    }

    // "Animate windows", "Duration", the curve and the apps left out go to the
    // effect's own group in kwinrc (names as in glide/.../config/main.xml)
    function pushSettings() {
        const s = settings;
        const v = { Active: s.tileAnimate ? "true" : "false", Duration: String(s.tileAnimMs),
                    Curve: String(s.motionCurve), Exclude: String(s.glideExclude) };
        let js = "var c = ConfigFile('kwinrc'); c.group = " +
                JSON.stringify("Effect-" + effectId) + ";";
        for (const k in v)
            js += " c.writeEntry(" + JSON.stringify(k) + ", " + JSON.stringify(v[k]) + ");";
        plasma.run(js);
        if (loaded) pushLater.restart();
    }
    // plasmashell writes in the background: tell the effect a moment later
    property Timer pushLater: Timer {
        interval: 400
        onTriggered: glide.send(glide.doReconfigure, [glide.effectId])
    }
    // a slider sends many values: only the last one is written
    property Timer writeSoon: Timer { interval: 300; onTriggered: glide.pushSettings() }
    property Connections watch: Connections {
        target: glide.settings
        function onTileAnimateChanged() { glide.writeSoon.restart(); }
        function onTileAnimMsChanged() { glide.writeSoon.restart(); }
        function onMotionCurveChanged() { glide.writeSoon.restart(); }
        function onGlideExcludeChanged() { glide.writeSoon.restart(); }
    }
    onLoadedChanged: if (loaded) writeSoon.restart()
}
