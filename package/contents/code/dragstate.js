.pragma library
// What the pointer is doing with a window, as a state machine: one table,
// no KWin, so every combination can be tested (tests/test_logic.py).
//
// States (phase):
//   idle      nothing going on
//   moving    a window is being dragged         (win: its id)
//   resizing  a window is being resized         (win: its id)
//   placing   a window the script just placed is still being held there
//             (KWin's own maximize/quick tiling may try to move it right after)
//
// Events ({ type, win }):
//   moveStart, resizeStart, step, finish   KWin's interactive move/resize
//   closed                                  a window went away
//   modeChanged                             snapping <-> automatic tiling
//   placeStart, placeDone                   holding a placed window
//
// next(state, event) -> { state, act: [names of what to do, in order] }
// Actions: beginDrag, updateDrag, finishDrag, endDrag (drag dropped without
// result), beginResize, updateResize, finishResize, endResize, cancelPlace.

function initial() { return { phase: "idle", win: "" }; }

function to(phase, win, act) {
    return { state: { phase: phase, win: win || "" }, act: act || [] };
}
function stay(st, act) { return { state: { phase: st.phase, win: st.win }, act: act || [] }; }

// a new move or resize while something else runs: KWin sent no "finish" for
// the last one (it happens). Close that one first, then start the new one.
function start(st, ev) {
    const before = [];
    if (st.phase === "moving") before.push("endDrag");
    if (st.phase === "resizing") before.push("endResize");
    if (st.phase === "placing") before.push("cancelPlace");
    if (ev.type === "moveStart") return to("moving", ev.win, before.concat(["beginDrag"]));
    return to("resizing", ev.win, before.concat(["beginResize"]));
}

const TABLE = {
    idle: {
        step: function (st) { return stay(st); },              // not ours: ignore
        finish: function (st) { return stay(st); },
        closed: function (st) { return stay(st); },
        modeChanged: function (st) { return stay(st); },
        placeStart: function (st, ev) { return to("placing", ev.win); },
        placeDone: function (st) { return stay(st); }
    },
    placing: {
        step: function (st) { return stay(st); },
        finish: function (st) { return stay(st); },
        closed: function (st, ev) { return ev.win === st.win ? to("idle", "", ["cancelPlace"]) :
                stay(st); },
        modeChanged: function (st) { return stay(st); },
        placeStart: function (st, ev) { return to("placing", ev.win,
                ev.win === st.win ? [] : ["cancelPlace"]); },
        placeDone: function (st, ev) {
            return !ev.win || ev.win === st.win ? to("idle") : stay(st);
        }
    },
    moving: {
        step: function (st, ev) { return ev.win === st.win ? stay(st, ["updateDrag"]) : stay(st); },
        finish: function (st, ev) { return ev.win === st.win ? to("idle", "", ["finishDrag"]) :
                stay(st); },
        closed: function (st, ev) { return ev.win === st.win ? to("idle", "", ["endDrag"]) :
                stay(st); },
        modeChanged: function () { return to("idle", "", ["endDrag"]); },
        placeStart: function (st) { return stay(st); },      // another window is held
        placeDone: function (st) { return stay(st); }
    },
    resizing: {
        step: function (st, ev) { return ev.win === st.win ? stay(st, ["updateResize"]) :
                stay(st); },
        finish: function (st, ev) { return ev.win === st.win ? to("idle", "", ["finishResize"]) :
                stay(st); },
        closed: function (st, ev) { return ev.win === st.win ? to("idle", "", ["endResize"]) :
                stay(st); },
        modeChanged: function (st) { return stay(st); },     // a resize goes on
        placeStart: function (st) { return stay(st); },
        placeDone: function (st) { return stay(st); }
    }
};

var STATES = Object.keys(TABLE);
var EVENTS = ["moveStart", "resizeStart", "step", "finish", "closed", "modeChanged",
    "placeStart", "placeDone"];

function next(st, ev) {
    const s = st && TABLE[st.phase] ? st : initial();
    if (!ev || EVENTS.indexOf(ev.type) < 0) return stay(s);
    // nothing can start without knowing which window it is about
    if (!ev.win && (ev.type === "moveStart" || ev.type === "resizeStart" ||
            ev.type === "placeStart")) return stay(s);
    if (ev.type === "moveStart" || ev.type === "resizeStart") {
        // the same window again: KWin repeated itself, nothing new
        if ((s.phase === "moving" && ev.type === "moveStart" ||
                s.phase === "resizing" && ev.type === "resizeStart") && ev.win === s.win)
            return stay(s);
        return start(s, ev);
    }
    return TABLE[s.phase][ev.type](s, ev);
}
