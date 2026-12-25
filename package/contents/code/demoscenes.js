.pragma library
.import "i18n.js" as I
.import "tiling.js" as T
// The frames of the live previews in the editor (LiveDemo.qml). A frame:
// { w: { name: [x, y, w, h] (0..1 of the screen) }, cur: cursor [x, y],
//   lift / top: the window that is held / on top, pv: preview rect,
//   glow / glowH: a highlighted edge, text: the caption }
// cfg: the settings, tl: the tiler (for the tiling layouts).

// push a window against an edge or a corner
function edges(cfg) {
    const f = [];
    let names = ["A"];
    const mid = [0.3, 0.3, 0.4, 0.42];
    const topR = [0, 0, 1, 1];
    const topText = I.tr("Top edge: maximize");
    f.push({ w: { A: mid }, cur: [0.5, 0.33],
            text: I.tr("Drag a window against an edge…") });
    f.push({ w: { A: [0.02, 0.3, 0.4, 0.42] }, lift: "A", cur: [0.01, 0.4],
            pv: [0, 0, 0.5, 1], text: I.tr("Left edge: left half") });
    f.push({ w: { A: [0, 0, 0.5, 1] }, cur: [0.12, 0.03],
            text: I.tr("Left edge: left half") });
    f.push({ w: { A: mid }, lift: "A", cur: [0.5, 0.33],
            text: I.tr("Drag a window against an edge…") });
    {
        f.push({ w: { A: [0.3, 0, 0.4, 0.42] }, lift: "A", cur: [0.5, 0.005], pv: topR,
                text: topText });
        f.push({ w: { A: topR }, cur: [0.5, 0.03], text: topText });
        f.push({ w: { A: mid }, lift: "A", cur: [0.5, 0.33],
                text: I.tr("Drag a window against an edge…") });
    }
    f.push({ w: { A: [0.58, 0.56, 0.4, 0.42] }, lift: "A", cur: [0.99, 0.99],
            pv: [0.5, 0.5, 0.5, 0.5], text: I.tr("Corner: a quarter") });
    f.push({ w: { A: [0.5, 0.5, 0.5, 0.5] }, cur: [0.75, 0.53],
            text: I.tr("Corner: a quarter") });
    return { names: names, frames: f };
}

// windows stick together, shared edges move together
function magnet(cfg) {
    const f = [];
    let names = ["A", "B", "C"];
    const g = cfg && cfg.magnetGap ? 0.012 : 0;
    // the whole screen is used: B and C fill the right side,
    // A comes from the left and ends up filling the left side
    const aw = 0.34, ah = 0.55, ay = 0.2;
    const right = function (edge, split) {
        return { B: [edge + g, 0, 1 - edge - g, split - g / 2],
                 C: [edge + g, split + g / 2, 1 - edge - g, 1 - split - g / 2] };
    };
    const scene = function (a, edge, split) { const r = right(edge, split);
            return { A: a, B: r.B, C: r.C }; };
    const e0 = 0.5, s0 = 0.5;
    const full = function (edge) { return [0, 0, edge, 1]; };
    f.push({ w: scene([0.04, ay, aw, ah], e0, s0), cur: [0.21, ay + 0.02],
            text: I.tr("Move a window towards others…") });
    f.push({ w: scene([0.1, ay, aw, ah], e0, s0), lift: "A", cur: [0.27, ay + 0.02],
            text: I.tr("Move a window towards others…") });
    f.push({ w: scene([e0 - aw, ay, aw, ah], e0, s0), lift: "A",
            cur: [e0 - aw / 2, ay + 0.02], glow: [e0, ay, ah],
            text: I.tr("Close by, the edges stick together") });
    f.push({ w: scene(full(e0), e0, s0), cur: [0.01, 0.98], glow: [e0, 0, 1],
            text: I.tr("Resizing snaps too – here to the full height") });
    // sticky edges: one shared edge, all neighbours follow
    f.push({ w: scene(full(e0), e0, s0), cur: [e0, 0.4], glow: [e0, 0, 1],
            text: I.tr("Drag a shared edge…") });
    f.push({ w: scene(full(e0 + 0.14), e0 + 0.14, s0), cur: [e0 + 0.14, 0.4],
            glow: [e0 + 0.14, 0, 1],
            text: I.tr("…the neighbours grow and shrink with it") });
    f.push({ w: scene(full(e0 - 0.12), e0 - 0.12, s0), cur: [e0 - 0.12, 0.4],
            glow: [e0 - 0.12, 0, 1],
            text: I.tr("…the neighbours grow and shrink with it") });
    f.push({ w: scene(full(e0 - 0.12), e0 - 0.12, s0 + 0.18), cur: [0.75, s0 + 0.18],
            glowH: [e0 - 0.12, s0 + 0.18, 1 - e0 + 0.12],
            text: I.tr("…in every direction") });
    f.push({ w: scene(full(e0), e0, s0), cur: [0.75, s0],
            text: I.tr("…in every direction") });
    return { names: names, frames: f };
}

// windows join and leave, the others make room
function tiling(cfg, tl) {
    const f = [];
    let names = ["1", "2", "3", "4"];
    // laid out on a 1600×900 screen (the layouts round to pixels), then scaled
    const o = { gap: 14, margin: 14, ratio: cfg ? cfg.tileRatio / 100 : 0.55, masters: cfg ?
            cfg.tileMasters : 1,
                flip: cfg ? cfg.tileFlip : false, single: cfg ? cfg.tileSingleWidth / 100 :
                        1 };
                const layoutFor = function (n) { return tl ? tl.choice.layoutFor(n) : "tile"; };
    const at = function (n) {
        const kindN = layoutFor(n);
        const oo = Object.assign({ zones: tl ? tl.zonesOf(kindN) : null }, o);
        const rs = T.arrange(kindN, n, { x: 0, y: 0, width: 1600, height: 900 }, oo);
        const w = {};
        for (let i = 0; i < n; i++) w[names[i]] = [rs[i].x / 1600, rs[i].y / 900,
                rs[i].width / 1600, rs[i].height / 900];
        return w;
    };
    f.push({ w: at(1), text: I.tr("One window") });
    f.push({ w: at(2), top: "2", text: I.tr("A new window joins") });
    f.push({ w: at(3), top: "3", text: I.tr("A new window joins") });
    f.push({ w: at(4), top: "4", text: I.tr("A new window joins") });
    const w3 = at(3), three = {};
    three["1"] = w3["1"]; three["2"] = w3["2"]; three["4"] = w3["3"];
    f.push({ w: three, text: I.tr("One closes – the others fill the gap") });
    const w2 = at(2);
    f.push({ w: { "1": w2["1"], "4": w2["2"] },
            text: I.tr("One closes – the others fill the gap") });
    return { names: names, frames: f };
}

// drop A onto B and they trade places
function swap() {
    const f = [];
    let names = ["A", "B"];
    const L = [0.015, 0.03, 0.475, 0.94], R = [0.51, 0.03, 0.475, 0.94];
    f.push({ w: { A: L, B: R }, cur: [0.25, 0.06], text: I.tr("Grab window A…") });
    f.push({ w: { A: [0.33, 0.2, 0.475, 0.6], B: R }, lift: "A", top: "A",
            cur: [0.56, 0.23], text: I.tr("…drag it onto window B…") });
    f.push({ w: { A: [0.5, 0.22, 0.475, 0.6], B: R }, lift: "A", top: "A",
            cur: [0.74, 0.25], pv: R, swap: true, text: I.tr("…drag it onto window B…") });
    f.push({ w: { A: R, B: L }, top: "A", cur: [0.74, 0.25],
            text: I.tr("…let go: they trade places") });
    f.push({ w: { A: R, B: L }, top: "A", cur: [0.74, 0.25],
            text: I.tr("…let go: they trade places") });
    return { names: names, frames: f };
}
