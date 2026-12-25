import QtQuick
import "../../code/debug.js" as D
import QtCore

// Reads the window decoration (theme, buttons, title bar sizes, font) so the editor
// can draw a matching title bar.

Item {
    visible: false
    id: deco
    required property KwinConfig kwinrc
    required property string configHome   // ~/.config
    required property string dataHome     // ~/.local/share
    // the decoration was read again (KDE's own options may have changed too)
    signal decorationRead()

    readonly property string missing: kwinrc.missing
    function readLayered(key, fallback) {
        return kwinrc.read("org.kde.kdecoration2/" + key, fallback);
    }
    function readDecoration() {
        kwinrc.sync();
        const lib = readLayered("library", "org.kde.breeze");
        const th = readLayered("theme", "");
        const bl = readLayered("ButtonsOnLeft", "MS");
        const br = readLayered("ButtonsOnRight", "HIAX");
        deco.decoLibrary = lib; deco.decoTheme = th; deco.buttonsLeft = bl; deco.buttonsRight = br;
        readMetrics();
        decorationRead();           // button size or font can change without the theme changing
        D.info("decoration", lib + " " + (th || "(no theme)") + " left: " + bl + " right: " + br +
                " title bar: " + deco.titleBarHeight + " buttons: " + deco.decoMaxW + "/" +
                deco.decoCloseW + "x" + deco.decoButtonH);
    }
    function auroraeRc(dir) { return "file://" + dir + "/aurorae/themes/" + deco.auroraeName + "/" +
            deco.auroraeName + "rc"; }
    function readFrom(layers, key, fallback) { return kwinrc.readFrom(layers, key, fallback); }
    // the theme's own rc file, wherever it is installed
    Settings { id: aurHome;  location: deco.auroraeRc(dataHome) }
    Settings { id: aurLocal; location: deco.auroraeRc("/usr/local/share") }
    Settings { id: aurSys;   location: deco.auroraeRc("/usr/share") }
    // "Button size" from the decoration settings page (Aurorae)
    Settings { id: aurCfgUser;     location: "file://" + configHome + "/auroraerc" }
    Settings { id: aurCfgDefaults; location: "file://" + configHome + "/kdedefaults/auroraerc" }
    // Breeze keeps its options in breezerc
    Settings { id: breezeUser;     location: "file://" + configHome + "/breezerc" }
    Settings { id: breezeDefaults; location: "file://" + configHome + "/kdedefaults/breezerc" }
    // title font
    Settings { id: globalsUser;     location: "file://" + configHome + "/kdeglobals" }
    Settings { id: globalsDefaults; location: "file://" + configHome +
            "/kdedefaults/kdeglobals" }
    Settings { id: globalsSystem;   location: "file:///etc/xdg/kdeglobals" }
    FontMetrics { id: titleMetrics; font: deco.titleFont }
    // "Noto Sans,10,-1,5,700,0,..." (Qt 6) or "...,5,75,..." (Qt 5)
    function parseFont(s) {
        const f = Qt.font({ family: Qt.application.font.family,
                pointSize: Qt.application.font.pointSize });
        const p = String(s || "").split(",");
        if (p.length < 2 || !p[0]) return f;
        f.family = p[0];
        const size = parseFloat(p[1]);
        if (size > 0) f.pointSize = size;
        else if (parseInt(p[2]) > 0) f.pixelSize = parseInt(p[2]);
        let w = parseInt(p[4]);
        if (w > 0) {
            // Qt 5 scale
            if (w <= 99) w = w >= 75 ? 700 : (w >= 63 ? 600 : (w >= 57 ? 500 : 400));
            f.weight = w;
        }
        if (p[5] === "1") f.italic = true;
        return f;
    }
    function readMetrics() {
        const all = [aurHome, aurLocal, aurSys, aurCfgUser, aurCfgDefaults, breezeUser,
                breezeDefaults,
                     globalsUser, globalsDefaults, globalsSystem];
        all.forEach(function (r) {
            try { r.sync(); } catch (e) { D.error("deco", "settings not read", e); }
        });
        const g = [globalsUser, globalsDefaults, globalsSystem];
        deco.titleFont = parseFont(readFrom(g, "WM/activeFont", readFrom(g, "font", "")));
        if (deco.auroraeName) aurorae();
        else breezeLike();
    }

    // an Aurorae (SVG) theme: sizes come from the theme's rc file
    function aurorae() {
        const t = [aurHome, aurLocal, aurSys];
        const num = function (k, d) {
            const v = parseFloat(readFrom(t, "Layout/" + k, ""));
            return isNaN(v) ? d : v;
        };
        // ButtonSize is stored with an offset of 2 to KDecoration's BorderSize enum
        const sizeIdx = parseInt(readFrom([aurCfgUser, aurCfgDefaults], deco.auroraeName +
                "/ButtonSize", "1"));
        const factor = [0.8, 1.0, 1.2, 1.4, 1.6, 1.8, 2.0][isNaN(sizeIdx) ? 1 :
                Math.max(0, Math.min(6, sizeIdx))];
        const bw = num("ButtonWidth", 20), bh = num("ButtonHeight", 20);
        const top = num("TitleEdgeTop", 5), bottom = num("TitleEdgeBottom", 5);
        const marginTop = num("ButtonMarginTop", 0);
        deco.decoButtonH = Math.round(bh * factor);
        deco.decoMaxW = Math.round(num("ButtonWidthMaximizeRestore", bw) * factor);
        deco.decoCloseW = Math.round(num("ButtonWidthClose", bw) * factor);
        deco.decoSpacing = Math.round(num("ButtonSpacing", 5) * factor);
        deco.decoEdgeLeft = num("TitleEdgeLeft", 5);
        deco.decoEdgeRight = num("TitleEdgeRight", 5);
        deco.titleGapLeft = num("TitleBorderLeft", 5);
        deco.titleGapRight = num("TitleBorderRight", 5);
        deco.titleBarHeight = Math.round(top +
                Math.max(num("TitleHeight", 20), deco.decoButtonH + marginTop) + bottom);
        deco.decoButtonTop = Math.round(top + marginTop);
        const al = readFrom(t, "TitleAlignment", "Left").toLowerCase();
        deco.titleAlign = al === "center" ? "center" : (al === "right" ? "right" : "left");
        const c = readFrom(t, "ActiveTextColor", "").split(",").map(Number);
        deco.titleColor = c.length >= 3 && !c.some(isNaN)
                ? Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, c.length > 3 ? c[3] / 255 : 1)
                : "transparent";
    }

    // Breeze style metrics: buttons are a multiple of the font's grid unit
    function breezeLike() {
        // gridUnit
        const unit = Math.max(8, Math.round(titleMetrics.tightBoundingRect("M").height));
        // smallSpacing
        const small = Math.max(2, Math.floor(unit / 4));
        const b = [breezeUser, breezeDefaults];
        const isBreeze = deco.decoLibrary === "org.kde.breeze";
        const bs = isBreeze ? readFrom(b, "Windeco/ButtonSize", "ButtonDefault") : "ButtonDefault";
        const mult = { ButtonTiny: 1, ButtonSmall: 1.5, ButtonDefault: 2, ButtonLarge: 2.5,
                       ButtonVeryLarge: 3.5 }[bs] || 2;
        deco.decoButtonH = deco.decoMaxW = deco.decoCloseW = Math.round(unit * mult);
        // Breeze: 2 x smallSpacing above, below and between the buttons
        deco.decoSpacing = 2 * small;
        deco.decoEdgeLeft = deco.decoEdgeRight = 2 * small;
        deco.titleGapLeft = deco.titleGapRight = 2 * small;
        deco.titleBarHeight = Math.max(deco.decoButtonH, Math.ceil(titleMetrics.height)) +
                4 * small;
        deco.decoButtonTop = Math.round((deco.titleBarHeight - deco.decoButtonH) / 2);
        const al = isBreeze ? readFrom(b, "Windeco/TitleAlignment", "AlignCenterFullWidth") :
                "AlignCenterFullWidth";
        deco.titleAlign = al === "AlignLeft" ? "left" : (al === "AlignRight" ? "right" : "center");
        deco.titleColor = "transparent";
    }

    // ------------------------------------------------------ window decoration
    // Read when the editor opens and checked again every second while it is open.
    property string decoLibrary: "org.kde.breeze"
    property string decoTheme: ""
    property string buttonsLeft: "MS"
    property string buttonsRight: "HIAX"
    // only an Aurorae decoration has SVG buttons we can draw ourselves
    readonly property string auroraeName: decoLibrary.indexOf("org.kde.kwin.aurorae") === 0
                                          && decoTheme.indexOf("__aurorae__svg__") === 0
                                          ? decoTheme.slice("__aurorae__svg__".length) : ""
    // ------------------------------------------------ title bar measurements
    // The editor draws its own title bar, so it copies the sizes the real
    // decoration uses: height, button size and spacing, font and alignment.
    property int titleBarHeight: 32
    property int decoButtonH: 22
    property int decoMaxW: 22
    property int decoCloseW: 22
    property int decoButtonTop: 5
    property int decoSpacing: 4
    property int decoEdgeLeft: 8
    property int decoEdgeRight: 8
    property int titleGapLeft: 6
    property int titleGapRight: 6
    property string titleAlign: "center"      // left, center, right
    property color titleColor: "transparent"  // transparent = system text color
    property font titleFont: Qt.application.font
}
