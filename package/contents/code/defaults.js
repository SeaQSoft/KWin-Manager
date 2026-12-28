.pragma library
// Default values of every setting and the groups the editor resets together.

var values = {
    snapEnabled: true, showPreview: true, restoreSize: true,
    windowGap: 0, edgeMargin: 0,
    themeMode: 0, useSystemAccent: true, customAccent: "#4cc2ff",
    barOpacity: 96, barScale: 100, thumbWidth: 96, cornerRadius: 8,
    perRow: 0, showLayoutName: false,
    triggerDistance: 24, twoStage: true, peekDistance: 140,
    activationWidth: 100, showDelay: 40, hideDelay: 150, hideMargin: 56,
    slideDistance: 24, slideInDuration: 220, slideOutDuration: 150,
    easingStyle: 0, fadeEnabled: true, editorSnapping: true,
    previewAccent: true,
    edgeEnabled: true,
    edgeSmart: true, edgePreview: true, edgeDistance: 4, edgeCornerSize: 20, edgeDelay: 60,
    magnetEnabled: true, magnetDistance: 10, magnetWindows: true, magnetScreen: true,
    magnetResize: true, magnetGap: false, magnetResist: 24, magnetCorners: false,
    stickyEnabled: true, stickyAligned: true, stickyShake: true, stickyDim: true, stickySync: true,
    edgeFill: true, edgeFillDelay: 700, kdeEdgesOff: true, kdeSnapOff: true,
    keysEnabled: true, keyScheme: "ctrlalt", keysVersion: 0, tuneVersion: 0,
    tileEnabled: true, tileLayout: "tile", tileRatio: 55, tileMasters: 1,
    tileInsert: 0, tileFlip: false, tileSingleWidth: 100, tileSingleNoGap: false,
    tileRulesOn: false,
            tileRules: "[{\"n\":2,\"l\":\"columns\"},{\"n\":3,\"l\":\"tile\"},"
        + "{\"n\":5,\"l\":\"grid\"}]",
    tileAnimate: true, tileAnimMs: 160, motionCurve: 0,
    glideExclude: "krunner,yakuake", tileKwinTiles: false, tileFloatApps: "",
    swapEnabled: true, swapDrag: true, swapPreview: true, swapAnimate: true,
    swapOwnDepth: true, swapDepth: 45, swapHoldOff: true, swapHoldMs: 700,
    pickerEnabled: true, pickerKeys: true, pickerMax: false, pickerMaxSide: 0
    };

var groupGeneral = ["snapEnabled", "showPreview", "restoreSize", "windowGap", "edgeMargin"];
var groupAppearance = ["themeMode", "useSystemAccent", "customAccent", "barOpacity", "barScale",
        "thumbWidth", "cornerRadius", "perRow", "showLayoutName", "previewAccent"];
var groupEdges = ["edgeEnabled", "edgeSmart",
        "edgePreview", "edgeDistance", "edgeCornerSize", "edgeDelay", "edgeFill", "edgeFillDelay",
        "kdeEdgesOff"];
var groupMagnet = ["magnetEnabled", "magnetDistance", "magnetWindows", "magnetScreen",
        "magnetResize", "magnetGap", "magnetResist", "magnetCorners", "stickyEnabled",
        "stickyAligned", "stickyShake", "stickyDim", "stickySync", "kdeSnapOff"];
var groupTiling = ["tileEnabled", "tileLayout", "tileRatio", "tileMasters",
        "tileInsert", "tileFlip", "tileSingleWidth", "tileSingleNoGap", "tileRulesOn", "tileRules",
        "tileAnimate", "tileAnimMs", "motionCurve", "glideExclude", "tileKwinTiles",
        "tileFloatApps"];
var groupSwap = ["swapEnabled", "swapDrag", "swapPreview", "swapAnimate", "swapOwnDepth",
        "swapDepth", "swapHoldOff", "swapHoldMs"];
var groupPicker = ["pickerEnabled", "pickerKeys", "pickerMax", "pickerMaxSide"];
var groupBehavior = ["triggerDistance", "twoStage", "peekDistance", "activationWidth", "showDelay",
        "hideDelay", "hideMargin", "slideDistance", "slideInDuration", "slideOutDuration",
        "easingStyle", "fadeEnabled"];
