.pragma library
.import "debug.js" as D
.import "languages.js" as Langs
.import "sources.js" as Sources

// Picks the UI language from the system (Plasma's language setting ends up in
// Qt's uiLanguages) and falls back to English. English source strings are the
// lookup keys, so a missing translation simply shows the English text.

var RTL = ["ar", "he", "fa", "ur"];

function pick() {
    let wanted = [];
    try {
        wanted = wanted.concat(Qt.locale().uiLanguages || []);
    } catch (e) { D.quiet("i18n", "older Qt: no uiLanguages", e); }
    try { wanted.push(Qt.locale().name); } catch (e) { D.quiet("i18n", "no locale", e); }

    for (let i = 0; i < wanted.length; i++) {
        let l = String(wanted[i]).replace(/-/g, "_");
        if (!l) continue;
        let base = l.split("_")[0].toLowerCase();

        if (base === "zh") {
            // Script tags win over regions: zh_Hant_HK -> Traditional
            if (/Hant|_TW|_HK|_MO/.test(l)) return "zh_TW";
            return "zh_CN";
        }
        if (base === "pt") return /_BR/.test(l) ? "pt_BR" : "pt";
        if (base === "sr") return /Latn|latin/.test(l) ? "sr@latin" : "sr";
        if (base === "nn" || base === "no") base = "nb";
        if (base === "fil") base = "tl";
        if (base === "en") return "en";
        if (Langs.available.indexOf(l) >= 0) return l;
        if (Langs.available.indexOf(base) >= 0) return base;
    }
    return "en";
}

var lang = pick();
// filled by main.qml from contents/lang/<lang>.qml before the app is created:
// English text -> translation
var table = {};

// texts: the language file's list, in the order of Sources.list (null or
// missing: the same as English)
function setTexts(texts) {
    const t = {};
    for (let i = 0; texts && i < texts.length; i++)
        if (texts[i] !== null && texts[i] !== "") t[Sources.list[i]] = texts[i];
    table = t;
}

function tr(s) {
    let out = table[s];
    if (out === undefined || out === "") out = s;
    // all placeholders in one pass: %10 stays %10, and a value that itself
    // contains "%2" is not replaced once more
    const args = arguments;
    return out.replace(/%(\d+)/g, function (m, n) {
        const i = parseInt(n, 10);
        return i >= 1 && i < args.length ? String(args[i]) : m;
    });
}

// Layout names starting with "@" are built-in and translated on display.
function layoutName(n) {
    n = String(n || "");
    return n.charAt(0) === "@" ? tr(n.slice(1)) : n;
}

function isRtl() {
    return RTL.indexOf(lang.split("_")[0]) >= 0;
}
