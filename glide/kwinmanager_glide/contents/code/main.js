"use strict";
// KWin Manager Glide - part of KWin Manager (second package), for KWin 6.
//
// A window that jumps to a new place (snap bar, screen edge, key, swap,
// tiling) gets its new size from KWin only once. This effect then lets the
// compositor move and stretch its picture from the old to the new rectangle
// and fades the old content into the new one. The app redraws one time.
//
// Left alone: dragging and resizing by hand, maximize and full screen (KWin's
// own effects do those), new windows, windows nobody sees, apps in the
// "Exclude" list, tiny jumps and fast streams of changes (live resize of
// neighbours). A new target on the way continues from where the picture is.
//
// Settings (config/main.xml) are written by KWin Manager, General → Motion.

const MIN_PX = 4;           // smaller jumps are not animated
const NEW_WINDOW_MS = 500;  // a window that just appeared is left alone
const STREAM_MS = 40;       // changes closer than this count as quick ...
const STREAM_COUNT = 2;     // ... and from the 3rd quick one on it is a stream
const MAXIMIZE_MS = 150;    // around a maximize KWin's own effect animates alone
const MAX_FADES = 4;        // at most this many cross-fades at the same time

// The motion curves, in the order of KWin Manager's list (code/ease.js there):
// KWin's curve for the animation and the same curve in JavaScript, so a new
// target can start where the picture really is.
const CURVES = [
    { qt: "OutCubic", at: (p) => 1 - Math.pow(1 - p, 3) },                         // Smooth
    { qt: "OutQuart", at: (p) => 1 - Math.pow(1 - p, 4) },                          // Quick
    { qt: "OutBack", at: (p) => { const c = 1.70158, q = p - 1;                     // Bouncy
                                  return 1 + (c + 1) * q * q * q + c * q * q; } },
    { qt: "OutExpo", at: (p) => (p >= 1 ? 1 : 1 - Math.pow(2, -10 * p)) },          // Dynamic
    { qt: "InOutQuad", at: (p) => (p < 0.5 ? 2 * p * p : 1 - Math.pow(2 - 2 * p, 2) / 2) },  // Soft
    { qt: "Linear", at: (p) => p },                                                 // Linear
];

const rectOf = (g) => ({ x: g.x, y: g.y, width: g.width, height: g.height });
const tiny = (a, b) => Math.abs(a.x - b.x) < MIN_PX && Math.abs(a.y - b.y) < MIN_PX &&
        Math.abs(a.width - b.width) < MIN_PX && Math.abs(a.height - b.height) < MIN_PX;
const mixRect = (a, b, k) => ({
    x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k,
    width: a.width + (b.width - a.width) * k, height: a.height + (b.height - a.height) * k,
});

class Glide {
    constructor() {
        this.fades = 0;         // cross-fades running now
        this.grabbed = null;    // the window last taken by hand
        this.loadConfig();
        effect.configChanged.connect(() => this.loadConfig());
        effect.animationEnded.connect((w, id) => this.ended(w, id));
        effects.windowAdded.connect((w) => this.manage(w, true));
        effects.stackingOrder.forEach((w) => this.manage(w, false));   // already open: not "new"
        this.say("loaded, " + this.baseMs + " ms, curve " + this.curve.qt +
                 ", debug " + (this.debug ? "on" : "off"));
    }

    // ------------------------------------------------------------ settings
    loadConfig() {
        this.baseMs = Number(effect.readConfig("Duration", 220)) || 220;
        this.active = String(effect.readConfig("Active", true)) !== "false";
        this.debug = String(effect.readConfig("Debug", false)) === "true";
        this.curve = CURVES[Number(effect.readConfig("Curve", 0))] || CURVES[0];
        this.exclude = String(effect.readConfig("Exclude", "krunner,yakuake"))
                .split(",").map((a) => a.trim().toLowerCase()).filter((a) => a);
    }
    // the duration after KDE's animation speed; 0 = animations are off in KDE
    duration() { return animationTime(this.baseMs); }
    // the journal shows warnings, plain print() output is filtered out by KWin
    say(text) {
        const line = "KWin Manager Glide: " + text;
        if (typeof console !== "undefined" && console.warn) console.warn(line);
        else print(line);
    }
    log(text) { if (this.debug) this.say(text); }

    // ------------------------------------------------------------ windows
    // everything Glide knows about a window lives in one object on it
    manage(w, isNew) {
        if (!w || w.kmGlide) return;
        w.kmGlide = { born: isNew ? Date.now() : 0, last: 0, quick: 0, maxAt: 0, run: null };
        w.windowFrameGeometryChanged.connect((win, old) => this.geometryChanged(win, old));
        w.windowMaximizedStateChanged.connect((win) => this.maximizedChanged(win));
        w.windowStartUserMovedResized.connect((win) => this.userGrab(win));
        w.windowFinishUserMovedResized.connect((win) => this.userDone(win));
    }
    excluded(w) {
        const cls = String(w.windowClass || "").toLowerCase().split(" ");
        return cls.some((part) => this.exclude.includes(part));
    }
    // KDE's own maximize effect on? Then it animates maximizing alone.
    // Unknown: assume it is on.
    kdeMaximize() {
        try { return effects.isEffectLoaded("maximize"); }
        catch (e) { this.log("isEffectLoaded failed: " + e); return true; }
    }
    // only while it is really still held: a missing "finished" never blocks
    holding(w) {
        const g = this.grabbed;
        if (!g || g === w) return false;
        let held = false;
        try { held = !g.deleted && (g.move || g.resize); } catch (e) { held = false; }
        if (!held) this.grabbed = null;
        return held;
    }

    // ------------------------------------------------------------ decisions
    // why this change is not animated ("" = animate it)
    skipReason(w, from, to) {
        const st = w.kmGlide, now = Date.now();
        if (w.deleted) return "gone";
        if (!this.active) return "switched off in KWin Manager";
        if (!(w.normalWindow || w.dialog || w.modal)) return "not a normal window";
        if (!w.managed || !w.visible || !w.onCurrentDesktop) return "not seen";
        if (w.minimized) return "minimized";
        if (w.fullScreen) return "full screen";
        if (w.move || w.resize) return "moved or resized by hand";
        // neighbours that follow a window being dragged or resized (linked resize)
        if (this.holding(w)) return "another window is held by hand";
        if (now - st.maxAt < MAXIMIZE_MS && this.kdeMaximize())
            return "maximize: left to KDE's maximize effect";
        if (now - st.born < NEW_WINDOW_MS) return "new window";
        if (this.excluded(w)) return "in the list of apps left out";
        if (tiny(from, to)) return "tiny change";
        if (this.duration() <= 0) return "animations off in KDE";
        return "";
    }

    // ------------------------------------------------------------ animation
    // where the picture is right now, so a new target goes on without a jump
    visible(run) {
        const p = Math.min(1, Math.max(0, (Date.now() - run.started) / Math.max(1, run.ms)));
        return mixRect(run.from, run.to, run.curve.at(p));
    }
    start(w, from, to) {
        const ms = this.duration(), curve = QEasingCurve[this.curve.qt];
        const resized = Math.round(from.width) !== to.width || Math.round(from.height) !== to.height;
        // the picture is stretched around its centre: move it by the centre offset
        const anims = [{
            type: Effect.Translation,
            from: { value1: (from.x + from.width / 2) - (to.x + to.width / 2),
                    value2: (from.y + from.height / 2) - (to.y + to.height / 2) },
            to: { value1: 0, value2: 0 },
        }];
        if (resized) anims.push({
            type: Effect.Size,
            from: { value1: from.width, value2: from.height },
            to: { value1: to.width, value2: to.height },
        });
        const run = { from, to, ms, curve: this.curve, started: Date.now(), fadeIds: null,
                      ids: animate({ window: w, duration: ms, curve, animations: anims }) };
        if (resized && this.fades < MAX_FADES) {
            run.fadeIds = animate({ window: w, duration: ms, curve,
                animations: [{ type: Effect.CrossFadePrevious, from: 0.0, to: 1.0 }] });
            this.fades++;
        }
        // keep the blur behind see-through windows while the picture moves
        w.setData(Effect.WindowForceBlurRole, true);
        w.kmGlide.run = run;
        this.log("glide " + JSON.stringify(from) + " -> " + JSON.stringify(to) + " in " + ms +
                 " ms, " + this.curve.qt + (run.fadeIds ? ", with fade" : ""));
    }
    // the run is over or replaced: free its fade and the blur
    finish(w) {
        const run = w.kmGlide && w.kmGlide.run;
        if (!run) return;
        if (run.fadeIds && !run.fadeDone) this.fades = Math.max(0, this.fades - 1);
        w.kmGlide.run = null;
        try { w.setData(Effect.WindowForceBlurRole, null); } catch (e) { this.log("blur: " + e); }
    }
    stop(w) {
        const run = w.kmGlide && w.kmGlide.run;
        if (!run) return;
        cancel(run.ids);
        if (run.fadeIds && !run.fadeDone) cancel(run.fadeIds);
        this.finish(w);
    }

    // ------------------------------------------------------------ signals
    geometryChanged(w, oldGeometry) {
        if (!w || !oldGeometry || !w.kmGlide) return;
        const st = w.kmGlide, to = rectOf(w.geometry), now = Date.now();
        // an app correcting its size right after a snap is not a stream yet
        st.quick = now - st.last < STREAM_MS ? st.quick + 1 : 0;
        st.last = now;
        const from = st.run ? this.visible(st.run) : rectOf(oldGeometry);   // new target on the way
        this.stop(w);
        if (st.quick >= STREAM_COUNT) { this.log("stream, left alone"); return; }
        const why = this.skipReason(w, from, to);
        if (why) { this.log("not animated: " + why); return; }
        this.start(w, from, to);
    }
    // the signal can come before or after the size change: both are covered
    maximizedChanged(w) {
        if (!w || !w.kmGlide) return;
        w.kmGlide.maxAt = Date.now();
        if (w.kmGlide.run && this.kdeMaximize()) {
            this.stop(w);
            this.log("maximize: left to KDE's maximize effect");
        }
    }
    userGrab(w) {
        this.grabbed = w || null;
        if (w && w.kmGlide && w.kmGlide.run) { this.stop(w); this.log("grabbed: animation stopped"); }
    }
    userDone(w) { if (!w || this.grabbed === w) this.grabbed = null; }
    ended(w, id) {
        const run = w && w.kmGlide && w.kmGlide.run;
        if (!run) return;
        if (run.ids.includes(id)) run.moveDone = true;
        if (run.fadeIds && !run.fadeDone && run.fadeIds.includes(id)) {
            run.fadeDone = true;
            this.fades = Math.max(0, this.fades - 1);
        }
        if (run.moveDone && (!run.fadeIds || run.fadeDone)) this.finish(w);
    }
}

new Glide();
