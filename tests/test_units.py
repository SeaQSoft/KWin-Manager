"""R4.4: unit tests for the pure JS modules that had none of their own
(geometry, edges, keys, layouts, shake) and the newer swap helpers."""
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


import json
def js(e, code): return e.evaluate(code).toVariant()
def jj(e, code): return json.loads(e.evaluate("JSON.stringify(" + code + ")").toString())

# ---------------------------------------------------------------- geometry
GE = module("geometry.js")
check("geometry: right/bottom", js(GE, "right(rect(10, 20, 30, 40))") == 40 and js(GE, "bottom(rect(10, 20, 30, 40))") == 60)
check("geometry: area never negative", js(GE, "area(rect(0, 0, -5, 10))") == 0)
check("geometry: overlap of two rects", js(GE, "overlapArea(rect(0, 0, 100, 100), rect(50, 50, 100, 100))") == 2500)
check("geometry: no overlap side by side", js(GE, "overlapArea(rect(0, 0, 100, 100), rect(100, 0, 100, 100))") == 0)
e = jj(GE, "resizedEdges(rect(0, 0, 100, 100), rect(0, 0, 150, 100))")
check("geometry: a resize to the right moved only the right edge", e.get("r") and not e.get("l") and not e.get("t") and not e.get("b"), e)

# ---------------------------------------------------------------- edges
ED = module("edges.js")
O = "{distance: 4, cornerPercent: 20, top: true, sides: true, bottom: true, corners: true}"
SCR = "rect(0, 0, 1920, 1080)"
def edge(x, y, blocked="{}"): return js(ED, "edgeAt({x: %d, y: %d}, %s, %s, %s)" % (x, y, SCR, O, blocked))
check("edges: left / right / top / bottom", [edge(1, 540), edge(1918, 540), edge(960, 1), edge(960, 1078)] == ["left", "right", "top", "bottom"])
check("edges: corners", [edge(1, 1), edge(1918, 1), edge(1, 1078), edge(1918, 1078)] == ["tl", "tr", "bl", "br"])
check("edges: in the middle nothing", edge(960, 540) == "")
check("edges: an edge where another screen continues never triggers", edge(1918, 540, "{right: true}") == "")
check("edges: every target zone exists", all(js(ED, "!!zoneFor('%s')" % n) for n in ("max", "top", "bottom", "left", "right", "tl", "tr", "bl", "br")))

# ---------------------------------------------------------------- keys
KE = module("keys.js")
texts = jj(KE, "ACTIONS.map(function (a) { return defaultText(a); })")
used = [t for t in texts if t]
check("keys: no two actions share a default key", len(used) == len(set(used)), [t for t in used if used.count(t) > 1][:3])
bad = [t for t in used if js(KE, "toText(fromText(%s))" % json.dumps(t)) != t]
check("keys: text -> code -> text gives the same text for every default key", not bad, bad[:3])
check("keys: every swap direction has an action", sorted(jj(KE, "Object.keys(SWAPS).map(function (k) { return SWAPS[k]; })")) == ["down", "left", "right", "up"])
check("keys: actionById finds an action, unknown -> nothing", js(KE, "!!actionById('KWinManagerSwapLeft') && !actionById('nope')") is True)

# ---------------------------------------------------------------- layouts
LA = module("layouts.js")
areas = jj(LA, "presets().map(function (p) { return zones(p.tree).reduce(function (s, z) { return s + z.w * z.h; }, 0); })")
check("layouts: the zones of every preset fill the whole area", all(abs(a - 1) < 1e-6 for a in areas), areas)
check("layouts: broken JSON falls back to one zone", js(LA, "zones(parseTree('{nonsense')).length") == 1)
check("layouts: splitting a zone gives two", js(LA, "zones(splitZone(leaf(), '', 'v')).length") == 2)
check("layouts: removing one of two zones leaves one", js(LA, "zones(removeZone(split('v', 0.5, leaf(), leaf()), 'a')).length") == 1)
r = jj(LA, "targetRect({x: 0, y: 32, width: 1920, height: 1048}, {x: 0, y: 0, w: 0.5, h: 1}, 10, 8)")
check("layouts: a left half keeps the margin outside and half the gap inside", r == {"x": 8, "y": 40, "width": 947, "height": 1032}, r)
check("layouts: ratios snap to common values", js(LA, "snapRatio(0.505, true)") == 0.5 and js(LA, "snapRatio(0.99, false)") == 0.92)

# ---------------------------------------------------------------- shake
SH = module("shake.js")
quick = js(SH, "(function () { var s = newShake(500); var n = 0; [600, 480, 610, 470].forEach(function (v, i) { n = shakeTimed(s, v, 90, i * 100, 1400); }); return n; })()")
slow = js(SH, "(function () { var s = newShake(500); var n = 0; [600, 480, 610, 470].forEach(function (v, i) { n = shakeTimed(s, v, 90, i * 1000, 1400); }); return n; })()")
pull = js(SH, "(function () { var s = newShake(500); var n = 0; [600, 800, 1000, 1400].forEach(function (v, i) { n = shakeTimed(s, v, 90, i * 50, 1400); }); return n; })()")
check("shake: a quick back and forth counts its turns", quick == 3, quick)
check("shake: turns far apart in time do not add up", slow < 3, slow)
check("shake: a fast pull in one direction never counts", pull == 0, pull)
calm = js(SH, "(function () { var s = newShake(500); var n = 0; [700, 400, 750, 380, 720].forEach(function (v, i) { n = shakeTimed(s, v, 90, i * 400, 1400, 250); }); return n; })()")
fast = js(SH, "(function () { var s = newShake(500); var n = 0; [600, 480, 610, 470].forEach(function (v, i) { n = shakeTimed(s, v, 90, i * 100, 1400, 250); }); return n; })()")
check("shake: a calm resize back and forth (400 ms per turn) does not let go", calm == 0, calm)
check("shake: a real quick shake still lets go with the turn limit", fast == 3, fast)

check("geometry: a window covered completely by one above is hidden", jj(GE, "hiddenBelow([{x:0,y:556,width:960,height:524},{x:0,y:32,width:1920,height:1048}])") == {"0": True})
check("geometry: a window partly covered still counts", jj(GE, "hiddenBelow([{x:0,y:556,width:960,height:524},{x:100,y:32,width:1820,height:1048}])") == {})
check("geometry: a window wider than its half moves in", jj(GE, "fitMinSize({x:960,y:32,width:960,height:1048},{width:1200,height:300},{x:0,y:32,width:1920,height:1048})") == {"x":720,"y":32,"width":1200,"height":1048})
check("geometry: a small enough window keeps its place", jj(GE, "fitMinSize({x:960,y:32,width:960,height:1048},{width:400,height:300},{x:0,y:32,width:1920,height:1048})") == {"x":960,"y":32,"width":960,"height":1048})
# ---------------------------------------------------------------- Window Picker
ST = module("snaptiles.js")
A0 = "{x:0,y:32,width:1920,height:1048}"
pt = jj(ST, "partition(%s,[{x:0,y:32,width:960,height:1048},{x:960,y:32,width:960,height:524}],0,4)" % A0)
check("sync tiles: left half + top-right quarter -> 3 tiles, one empty", pt is not None and len(pt) == 3 and sorted(t["index"] for t in pt) == [-1, 0, 1], pt)
check("sync tiles: the empty tile is the bottom-right quarter", [t["box"] for t in pt if t["index"] == -1] == [{"x":960,"y":556,"width":960,"height":524}], pt)
pg = jj(ST, "partition(%s,[{x:8,y:40,width:948,height:1032},{x:964,y:40,width:948,height:1032}],4,4)" % A0)
check("sync tiles: with a gap the cut lies in the middle of it", pg is not None and [t["box"]["x"] for t in pg] == [0, 960], pg)
check("sync tiles: overlapping windows -> no tiles", jj(ST, "partition(%s,[{x:0,y:32,width:1000,height:1048},{x:900,y:32,width:1020,height:1048}],0,4)" % A0) is None)
pf = jj(ST, "partition(%s,[{x:0,y:32,width:640,height:1048},{x:640,y:32,width:640,height:524},{x:640,y:556,width:640,height:524},{x:1280,y:32,width:640,height:1048}],0,4)" % A0)
check("sync tiles: three columns, middle split -> 4 tiles, none empty", pf is not None and len(pf) == 4 and all(t["index"] >= 0 for t in pf), pf)
check("sync tiles: touching windows are found", jj(ST, "touching([{x:0,y:32,width:960,height:1048},{x:960,y:32,width:960,height:524}],0,4)") is True)
check("sync tiles: windows far apart are not", jj(ST, "touching([{x:0,y:32,width:600,height:500},{x:1200,y:32,width:600,height:500}],0,4)") is False)
FS = module("freespace.js")
AREA = "{x:0,y:32,width:1920,height:1048}"
check("picker: right half snapped -> left half is free", jj(FS, "freeRects(%s,[{x:960,y:32,width:960,height:1048}])" % AREA) == [{"x":0,"y":32,"width":960,"height":1048}])
fr = jj(FS, "freeRects(%s,[{x:0,y:32,width:960,height:524}])" % AREA)
fr2 = jj(FS, "freeRects(%s,[{x:0,y:32,width:960,height:524},{x:960,y:32,width:960,height:1048}])" % AREA)
check("picker: top-left quarter snapped -> the right half comes first", fr[0] == {"x":960,"y":32,"width":960,"height":1048}, fr)
check("picker: ... and then the bottom-left quarter", fr2 == [{"x":0,"y":556,"width":960,"height":524}], fr2)
check("picker: no room left -> nothing", jj(FS, "freeRects(%s,[{x:0,y:32,width:1920,height:1048}])" % AREA) == [])
F = "{x:0,y:32,width:960,height:1048}"
check("picker: drag into the upper part of a free half -> top quarter", jj(FS, "dropTarget(%s,{x:400,y:100},251520)" % F) == {"rect":{"x":0,"y":32,"width":960,"height":524},"part":"first"})
check("picker: drag into the lower part -> bottom quarter", jj(FS, "dropTarget(%s,{x:400,y:1000},251520)" % F)["rect"] == {"x":0,"y":556,"width":960,"height":524})
check("picker: the middle -> the whole free half", jj(FS, "dropTarget(%s,{x:400,y:560},251520)" % F)["part"] == "all")
Q = "{x:0,y:32,width:960,height:524}"
check("picker: a quarter can be halved once more (an eighth)", jj(FS, "dropTarget(%s,{x:100,y:200},251520)" % Q)["rect"]["width"] == 480)
E = "{x:0,y:32,width:480,height:524}"
check("picker: an eighth is not split any more", jj(FS, "dropTarget(%s,{x:10,y:40},251520)" % E)["part"] == "all")
check("picker: rest of a split half is the other quarter", jj(FS, "rest(%s,{x:0,y:32,width:960,height:524})" % F) == {"x":0,"y":556,"width":960,"height":524})
check("picker: a window too big for the part does not fit", js(FS, "fits({x:0,y:0,width:480,height:500},{width:600,height:200})") is False)

# ---------------------------------------------------------------- Esc
XC = module("cancel.js")
check("Esc: window back at start, cursor moved = cancel", js(XC, "dragCancelled({x:0,y:0,width:10,height:10},{x:0,y:0,width:10,height:10},{x:290,y:0,width:10,height:10},{x:300,y:5},{x:5,y:5},8,1)") is True)
check("Esc: a real drop somewhere else is no cancel", js(XC, "dragCancelled({x:200,y:0,width:10,height:10},{x:0,y:0,width:10,height:10},{x:200,y:0,width:10,height:10},{x:300,y:5},{x:5,y:5},8,1)") is False)
check("Esc: the window never left its place (no steps): no cancel", js(XC, "dragCancelled({x:0,y:0,width:10,height:10},{x:0,y:0,width:10,height:10},{x:0,y:0,width:10,height:10},{x:300,y:5},{x:5,y:5},8,1)") is False)
check("Esc on resize: size back to the start = cancel", js(XC, "resizeCancelled({x:0,y:0,width:500,height:9},{x:0,y:0,width:500,height:9},{x:0,y:0,width:300,height:9},1)") is True)
check("Esc on resize: a real new size is kept", js(XC, "resizeCancelled({x:0,y:0,width:300,height:9},{x:0,y:0,width:500,height:9},{x:0,y:0,width:300,height:9},1)") is False)

# ---------------------------------------------------------------- swap helpers
SW = module("swap.js")
check("swap: isOver", js(SW, "isOver({x: 10, y: 10}, {x: 0, y: 0, width: 20, height: 20})") is True and js(SW, "isOver({x: 20, y: 10}, {x: 0, y: 0, width: 20, height: 20})") is False)
zones = "[{x: 0, y: 32, width: 960, height: 1048}, {x: 960, y: 32, width: 960, height: 1048}]"
check("swap: a place close to a half becomes exactly the half", jj(SW, "cleanPlace({x: 12, y: 40, width: 940, height: 1030}, %s, 48)" % zones) == {"x": 0, "y": 32, "width": 960, "height": 1048})
check("swap: a place far from every half stays", jj(SW, "cleanPlace({x: 300, y: 300, width: 600, height: 400}, %s, 48)" % zones) == {"x": 300, "y": 300, "width": 600, "height": 400})
check("swap: edges close to the screen edges go onto them", jj(SW, "toAreaEdges({x: 1272, y: 42, width: 640, height: 1030}, {x: 0, y: 32, width: 1920, height: 1048}, 0, 48)") == {"x": 1272, "y": 32, "width": 648, "height": 1048})
check("swap: coverage of half a window is 0.5", abs(js(SW, "coverage({x: 0, y: 0, width: 100, height: 100}, {x: 50, y: 0, width: 100, height: 100})") - 0.5) < 1e-9)
check("swap: stacked windows are recognised, side by side ones not", js(SW, "stacked({x: 10, y: 10, width: 80, height: 80}, {x: 0, y: 0, width: 100, height: 100}, 0.8)") is True and js(SW, "stacked({x: 0, y: 0, width: 100, height: 100}, {x: 100, y: 0, width: 100, height: 100}, 0.8)") is False)
check("swap: distanceIn finds windows only in that direction", js(SW, "distanceIn('right', {x: 0, y: 0, width: 100, height: 100}, {x: 200, y: 0, width: 100, height: 100}, 50, 50)") >= 0 and js(SW, "distanceIn('left', {x: 0, y: 0, width: 100, height: 100}, {x: 200, y: 0, width: 100, height: 100}, 50, 50)") < 0)

# P1: placeholders in one pass
IN = module("i18n.js")
check("i18n: %10 is not taken for %1 + 0", js(IN, "tr('%1 and %10', 'a')") == "a and %10")
check("i18n: a value with %2 inside is not replaced again", js(IN, "tr('%1 / %2', 'x%2', 'y')") == "x%2 / y")
check("i18n: a language file's texts go to the English texts by position",
      js(IN, "setTexts(['A', null]); tr(Sources.list[0]) + '|' + tr(Sources.list[1])") == "A|" + js(IN, "Sources.list[1]"))
check("i18n: a shorter list (trailing texts like English) keeps the rest English",
      js(IN, "setTexts(['A']); tr(Sources.list[5])") == js(IN, "Sources.list[5]"))

# ---------------------------------------------------------------- snap bar sizes
BM = module("barmetrics.js")
M1 = "metrics({scale: 1, thumbW: 72, aspect: 0.5625, perRow: 0, showName: false, count: 3})"
m = jj(BM, M1)
check("bar: 3 layouts in one row", m["cols"] == 3 and m["rows"] == 1 and m["fullW"] == 12 * 2 + 3 * 72 + 2 * 12, m)
check("bar: per row limits the columns", jj(BM, "metrics({scale: 1, thumbW: 72, aspect: 0.5625, perRow: 2, showName: true, count: 3})")["rows"] == 2)
check("bar: no layouts still has one cell", jj(BM, "metrics({scale: 1, thumbW: 72, aspect: 0.5, perRow: 0, showName: false, count: 0})")["cols"] == 1)
L2 = "[{zones: [{x: 0, y: 0, w: 0.5, h: 1}, {x: 0.5, y: 0, w: 0.5, h: 1}]}, {zones: [{x: 0, y: 0, w: 1, h: 1}]}]"
m2 = "metrics({scale: 1, thumbW: 72, aspect: 0.5, perRow: 0, showName: false, count: 2})"
check("bar: thumbnails a little taller than the screen", m["tw"] == 72 and m["th"] == 47, m)
check("bar: left zone of the first layout", jj(BM, "hit(%s, %s, 12 + 10, 12 + 10)" % (m2, L2)) == {"layout": 0, "zone": 0})
check("bar: right zone of the first layout", jj(BM, "hit(%s, %s, 12 + 60, 12 + 30)" % (m2, L2)) == {"layout": 0, "zone": 1})
check("bar: second layout", jj(BM, "hit(%s, %s, 12 + 72 + 12 + 5, 15)" % (m2, L2)) == {"layout": 1, "zone": 0})
check("bar: the gap between two thumbnails hits nothing", jj(BM, "hit(%s, %s, 12 + 72 + 5, 15)" % (m2, L2))["layout"] == -1)
check("bar: the padding hits nothing", jj(BM, "hit(%s, %s, 5, 5)" % (m2, L2))["layout"] == -1)

check("geometry: a rect seen from another origin", jj(GE, "relativeTo(rect(2000, 100, 300, 200), {x: 1920, y: 0})") == {"x": 80, "y": 100, "width": 300, "height": 200})

TTU = module("tiletree.js")
check("tiletree: same cuts within the tolerance are the same shape", js(TTU, "sameShape({dir: 'h', cuts: [979], kids: [{}, {}]}, {dir: 'h', cuts: [981], kids: [{}, {}]}, 6)") is True)
check("tiletree: other cuts or direction are another shape", js(TTU, "sameShape({dir: 'h', cuts: [979], kids: [{}, {}]}, {dir: 'h', cuts: [960], kids: [{}, {}]}, 6)") is False and js(TTU, "sameShape({dir: 'h', cuts: [979], kids: [{}, {}]}, {dir: 'v', cuts: [979], kids: [{}, {}]}, 6)") is False)
check("tiletree: no tiles vs tiles", js(TTU, "sameShape({leaf: 0}, {dir: 'h', cuts: [9], kids: [{}, {}]}, 6)") is False and js(TTU, "sameShape({leaf: 0}, {leaf: 0}, 6)") is True)

print("\n%d/%d checks passed" % (sum(results), len(results)))
sys.exit(0 if all(results) else 1)
