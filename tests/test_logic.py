"""Pure JS modules in code/ (no KWin, no QML): swap rules, colors, defaults."""
import os, sys
from PySide6.QtCore import QCoreApplication
from PySide6.QtQml import QJSEngine
HERE = os.path.dirname(os.path.abspath(__file__))
CODE = os.path.join(HERE, "..", "package", "contents", "code")
app = QCoreApplication(sys.argv)
results = []
def check(name, ok, info=""):
    results.append(bool(ok)); print(("PASS " if ok else "FAIL ") + name + ("" if ok else "  " + str(info)))

import re
def load_src(name):
    """Source of a code/*.js file; its .import lines become plain objects."""
    src = open(os.path.join(CODE, name), encoding="utf-8").read().replace(".pragma library", "")
    def imp(m):
        inner = load_src(m.group(1))
        own = open(os.path.join(CODE, m.group(1)), encoding="utf-8").read()
        names = re.findall(r"^(?:function|var|const) (\w+)", own, re.M)
        return "var %s = (function () {\n%s\nreturn {%s};\n})();" % (m.group(2), inner, ", ".join("%s: %s" % (n, n) for n in names))
    return re.sub(r'^\.import "([\w.]+)" as (\w+)$', imp, src, flags=re.M)

def module(name):
    e = QJSEngine(); e.installExtensions(QJSEngine.Extension.AllExtensions)
    src = load_src(name)
    src = src.replace("Qt.rgba(", "rgba(")
    e.evaluate("function rgba(r, g, b, a) { return {r: r, g: g, b: b, a: a}; }\n" + src)
    return e

S = module("swap.js")
def js(e, code): return e.evaluate(code).toVariant()
check("swap: no swap before moving 40 px", js(S, "movedEnough({x: 130, y: 100}, {x: 100, y: 100})") is False)
check("swap: armed after moving more than 40 px", js(S, "movedEnough({x: 150, y: 100}, {x: 100, y: 100})") is True)
check("swap: no start point -> never", js(S, "movedEnough({x: 900, y: 100}, null)") is False)
check("swap: own start place is recognised", js(S, "samePlace({x: 0, y: 32, width: 960, height: 1048}, {x: 1, y: 33, width: 960, height: 1047})") is True)
check("swap: another place is not", js(S, "samePlace({x: 960, y: 32, width: 960, height: 524}, {x: 0, y: 32, width: 960, height: 1048})") is False)

C = module("color.js")
check("color: luma of white is 1", abs(js(C, "luma({r: 1, g: 1, b: 1})") - 1) < 1e-9)
check("color: mix halfway", js(C, "mix({r: 0, g: 0, b: 0}, {r: 1, g: 1, b: 1}, 0.5).r") == 0.5)

D = module("defaults.js")
check("defaults: swap preview on by default", js(D, "values.swapPreview") is True)
check("defaults: every group key has a default", js(D, """(function () {
    const g = [groupGeneral, groupAppearance, groupEdges, groupMagnet, groupTiling, groupSwap, groupBehavior];
    for (const list of g) for (const k of list) if (!(k in values)) return k;
    return "";
})()""") == "")
Q = module("quick.js")
script = js(Q, 'writeScript({SnapEnabled: true, BarOpacity: 96}, "Ctrl+Alt+\\\\")')
check("quick: values are written", "c.writeEntry(\"SnapEnabled\", \"true\")" in script and "\"96\"" in script, script)
chk = QJSEngine(); chk.evaluate("function ConfigFile() { return { writeEntry: function (k, v) { this[k] = v; } }; }")
res = chk.evaluate(script + " c.ModeKey;")
check("quick: a backslash key keeps the script valid", not res.isError() and res.toString() == "Ctrl+Alt+\\", res.toString())
res = chk.evaluate(js(Q, 'writeScript({}, "Ctrl+Alt+\'")') + " c.ModeKey;")
check("quick: a quote key keeps the script valid", not res.isError() and res.toString() == "Ctrl+Alt+'", res.toString())
M = module("magnet.js"); H = module("hold.js")
SCR = "{x: 0, y: 0, width: 1920, height: 1080}"
O = "{distance: 10, windows: true, screen: true, gap: 0, resist: 0, corners: %s}"
ALL = "{l: true, r: true, t: true, b: true}"
r = js(M, "magnet({x: 6, y: 5, width: 400, height: 300}, [], %s, %s, %s)" % (SCR, O % "false", ALL))
check("magnet: near a corner only one border wins (no pull into the corner)", (r["x"] == 0) != (r["y"] == 0), r)
r = js(M, "magnet({x: 6, y: 5, width: 400, height: 300}, [], %s, %s, %s)" % (SCR, O % "true", ALL))
check("magnet: corners on -> into the corner", r["x"] == 0 and r["y"] == 0, r)
# a window far below another one is not pulled to line up with it
r = js(M, "magnet({x: 505, y: 600, width: 300, height: 200}, [{x: 500, y: 100, width: 400, height: 300}], %s, %s, %s)" % (SCR, O % "false", ALL))
check("magnet: no lining up with a window that is not next to it", r["x"] == 505, r)
# right below it: the left edges line up
r = js(M, "magnet({x: 505, y: 405, width: 300, height: 200}, [{x: 500, y: 100, width: 400, height: 300}], %s, %s, %s)" % (SCR, O % "false", ALL))
check("magnet: stacked right below -> left edges line up", r["x"] == 500 and r["y"] == 400, r)
# hysteresis + speed in holdStep
H.evaluate("var st = newHold({x: 0, y: 0, width: 400, height: 300}); var o = {distance: 10, windows: true, screen: true, gap: 0, resist: 24, holdMs: 120, corners: false};")
r1 = js(H, "holdStep({x: 100, y: 200, width: 400, height: 300}, {x: 110, y: 200, width: 400, height: 300}, [], %s, o, st, 1000, %s)" % (SCR, ALL))
r2 = js(H, "holdStep({x: 8, y: 200, width: 400, height: 300}, {x: 100, y: 200, width: 400, height: 300}, [], %s, o, st, 1100, %s)" % (SCR, ALL))
check("magnet: slow approach snaps to the border", r2["x"] == 0, r2)
r3 = js(H, "holdStep({x: 14, y: 200, width: 400, height: 300}, {x: 0, y: 200, width: 400, height: 300}, [], %s, o, st, 1200, %s)" % (SCR, ALL))
check("magnet: a snapped edge stays a little longer (no flicker)", r3["x"] == 0, r3)
r4 = js(H, "holdStep({x: 30, y: 200, width: 400, height: 300}, {x: 0, y: 200, width: 400, height: 300}, [], %s, o, st, 1300, %s)" % (SCR, ALL))
check("magnet: and lets go further out", r4["x"] == 30, r4)
H.evaluate("var st2 = newHold({x: 0, y: 0, width: 400, height: 300});")
js(H, "holdStep({x: 900, y: 200, width: 400, height: 300}, {x: 900, y: 200, width: 400, height: 300}, [], %s, o, st2, 1000, %s)" % (SCR, ALL))
r5 = js(H, "holdStep({x: 5, y: 200, width: 400, height: 300}, {x: 900, y: 200, width: 400, height: 300}, [], %s, o, st2, 1100, %s)" % (SCR, ALL))
check("magnet: a fast fling does not snap", r5["x"] == 5, r5)
TT = module("tiletree.js"); TL = module("tiling.js")
AREA = "{x: 0, y: 32, width: 1920, height: 1048}"
def tree_of(kind, n, gap=10, extra=""):
    TT.evaluate("var rs = (%s);" % TL.evaluate("JSON.stringify(arrange('%s', %d, %s, {gap: %d, margin: %d, ratio: 0.55, masters: 1%s}))" % (kind, n, AREA, gap, gap // 2, extra)).toString())
    return TT.evaluate("var t = build(rs, %s); t ? signature(t) + '|' + fits(t, rs, %d, 2) : 'null'" % (AREA, gap // 2)).toString()
check("tiles: main + stack -> side by side, stack one above the other", tree_of("tile", 3).startswith("h[") and "v[" in tree_of("tile", 3) and tree_of("tile", 3).endswith("|true"), tree_of("tile", 3))
check("tiles: columns -> one split with 3 parts", tree_of("columns", 3).count(",") == 3 and tree_of("columns", 3).endswith("|true"), tree_of("columns", 3))
check("tiles: grid fits", tree_of("grid", 4).endswith("|true"), tree_of("grid", 4))
check("tiles: dwindle fits", tree_of("dwindle", 4).endswith("|true"), tree_of("dwindle", 4))
check("tiles: one at a time (overlapping) has no tree", tree_of("monocle", 3) == "null", tree_of("monocle", 3))
check("tiles: a centered single window does not fit KWin tiles", tree_of("tile", 1, 10, ", single: 0.6").endswith("|false"), tree_of("tile", 1, 10, ", single: 0.6"))
worst = TL.evaluate("""(function () {
    let w = 1e9;
    for (const k of ["tile", "columns", "rows", "grid", "dwindle", "spiral", "centered"])
        for (let n = 1; n <= 40; n++)
            for (const g of [0, 20, 50])
                arrange(k, n, {x: 0, y: 32, width: 800, height: 568}, {gap: g, margin: g, ratio: 0.55})
                    .forEach(function (r) { w = Math.min(w, r.width, r.height); });
    return w; })()""").toNumber()
check("layouts: no window gets 0 px or less (1-40 windows, small screen, big gaps)", worst > 0, worst)
sp = TL.evaluate("arrange('spiral', 20, {x: 0, y: 32, width: 1920, height: 1048}, {gap: 20, margin: 20, ratio: 0.55}).reduce(function (m, r) { return Math.min(m, r.width, r.height); }, 1e9)").toNumber()
check("layouts: spiral with many windows becomes a grid instead of slivers", sp >= 100, sp)
# R2.1: the drag state machine - every state x every event, for the window
# itself, another window and no window
DS = module("dragstate.js")
def step(state, typ, win):
    r = js(DS, "JSON.stringify(next(%s, {type: %s, win: %s}))" % (json.dumps(state), json.dumps(typ), json.dumps(win)))
    return json.loads(r)
import json
states = [{"phase": "idle", "win": ""}, {"phase": "moving", "win": "a"}, {"phase": "resizing", "win": "a"}, {"phase": "placing", "win": "a"}]
events = js(DS, "EVENTS")
bad = []
for st in states:
    for ev in events:
        for w in ("a", "b", ""):
            try:
                r = step(st, ev, w)
                if r["state"]["phase"] not in ("idle", "moving", "resizing", "placing"): bad.append((st, ev, w, r))
                if r["state"]["phase"] in ("moving", "resizing", "placing") and not r["state"]["win"] and ev != "modeChanged": bad.append((st, ev, w, r))
            except Exception as e:
                bad.append((st, ev, w, str(e)))
check("dragstate: every state x event x window gives a valid state", not bad, bad[:3])
def run(evs, state=None):
    st = state or {"phase": "idle", "win": ""}; acts = []
    for (t, w) in evs:
        r = step(st, t, w); st = r["state"]; acts += r["act"]
    return st, acts
st, a = run([("moveStart", "a"), ("step", "a"), ("step", "a"), ("finish", "a")])
check("dragstate: a normal drag", st["phase"] == "idle" and a == ["beginDrag", "updateDrag", "updateDrag", "finishDrag"], a)
st, a = run([("moveStart", "a"), ("step", "b"), ("finish", "b")])
check("dragstate: steps/finish of another window are ignored", st == {"phase": "moving", "win": "a"} and a == ["beginDrag"], (st, a))
st, a = run([("moveStart", "a"), ("closed", "a")])
check("dragstate: dragged window closed -> drag dropped", st["phase"] == "idle" and a[-1] == "endDrag", a)
st, a = run([("moveStart", "a"), ("modeChanged", "")])
check("dragstate: mode switch ends a drag", st["phase"] == "idle" and a[-1] == "endDrag", a)
st, a = run([("resizeStart", "a"), ("modeChanged", ""), ("step", "a"), ("finish", "a")])
check("dragstate: a resize goes on over a mode switch", st["phase"] == "idle" and a == ["beginResize", "updateResize", "finishResize"], a)
st, a = run([("moveStart", "a"), ("moveStart", "b")])
check("dragstate: missing finish - the old drag is closed first", st == {"phase": "moving", "win": "b"} and a == ["beginDrag", "endDrag", "beginDrag"], (st, a))
st, a = run([("moveStart", "a"), ("moveStart", "a")])
check("dragstate: a repeated start changes nothing", a == ["beginDrag"], a)
st, a = run([("placeStart", "a"), ("moveStart", "a")])
check("dragstate: dragging a window that is being held stops the holding", st["phase"] == "moving" and a == ["cancelPlace", "beginDrag"], a)
st, a = run([("placeStart", "a"), ("placeDone", "a")])
check("dragstate: holding ends", st["phase"] == "idle" and a == [], a)
st, a = run([("finish", "a"), ("step", "a")])
check("dragstate: finish/step without a start do nothing", st["phase"] == "idle" and a == [], a)
r = json.loads(js(DS, "JSON.stringify(next(null, {type: 'nonsense'}))"))
check("dragstate: unknown input -> idle, nothing done", r["state"]["phase"] == "idle" and r["act"] == [], r)

# E: the defaults live in one place - the quick menu (main.xml) agrees with it
import re as _re
DF = module("defaults.js")
xml = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "package", "contents", "config", "main.xml")).read()
quick = {"ThemeMode": "themeMode", "SnapEnabled": "snapEnabled", "EdgeEnabled": "edgeEnabled", "MagnetEnabled": "magnetEnabled", "KeysEnabled": "keysEnabled", "SwapEnabled": "swapEnabled", "TileEnabled": "tileEnabled"}
bad = []
for k, c in quick.items():
    m = _re.search(r'name="%s"[^>]*><default>([^<]*)<' % k, xml)
    want = js(DF, "String(values.%s)" % c)
    if not m or m.group(1) != want: bad.append((k, m and m.group(1), want))
check("E: quick menu defaults (main.xml) match code/defaults.js", not bad, bad)
print("\n%d/%d checks passed" % (sum(results), len(results)))
