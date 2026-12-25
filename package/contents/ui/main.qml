import QtQuick
import "../code/i18n.js" as I
import "../code/debug.js" as D

// KWin Manager starts here. First the one language that is needed is loaded
// (contents/lang/<lang>.qml), then the script itself (App.qml) - so every
// text is translated from the start and the other 61 languages stay on disk.
Item {
    id: boot
    readonly property Item app: appLoader.item

    Loader { id: appLoader; active: false; source: "App.qml" }

    function loadLanguage() {
        if (I.lang === "en") return;
        const c = Qt.createComponent(Qt.resolvedUrl("../lang/" + I.lang + ".qml"));
        if (c.status !== Component.Ready) { D.error("i18n", "language " + I.lang + " not loaded",
                c.errorString()); return; }
        const o = c.createObject(boot);
        I.setTexts(o.data);
        o.destroy();
    }

    Component.onCompleted: {
        loadLanguage();
        appLoader.active = true;
    }
}
