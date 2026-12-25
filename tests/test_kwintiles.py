"""Automatic tiling with KWin's own tiles (setting tileKwinTiles), against the fake tile API in mock/."""
import os, sys
from PySide6.QtCore import QTimer, QPoint, QEventLoop, QUrl, QRectF
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine, QJSValue

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")
MOCK = os.path.join(HERE, "mock")
CFG = os.environ["XDG_CONFIG_HOME"]
try: os.remove(CFG + "/kwinmanager.ini")
except FileNotFoundError: pass

app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine()
eng.addImportPath(MOCK)
errs = []
eng.warnings.connect(lambda ws: [errs.append(w.toString()) for w in ws])
eng.load(QUrl.fromLocalFile(UI))
boot = eng.rootObjects()[0]; root = boot
from PySide6.QtQuick import QQuickItem as _QI
root = boot.findChild(_QI, "kwinmanager") or boot   # main.qml loads App.qml
J = eng.newQObject(root)
root.setProperty("kwinrcPollMs", 1000)   # tests: look at kwinrc every second
def part_call(part, name, *args):
    o = J.property(part)
    return o.property(name).callWithInstance(o, list(args))
ws = eng.singletonInstance("org.kde.kwin", "Workspace")
A, B, C = ws.property("testWin"), ws.property("otherWin"), ws.property("thirdWin")

results = []
def check(name, ok, info=""):
    results.append(ok)
    print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if info and not ok else ""))
def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()
def cfg(k, v=None):
    s = J.property("settings")
    if v is None: return s.property(k).toVariant()
    s.setProperty(k, v)
def geo(w):
    g = w.property("frameGeometry"); return (round(g.x()), round(g.y()), round(g.width()), round(g.height()))
def setgeo(w, x, y, wd, h): w.setProperty("frameGeometry", QRectF(x, y, wd, h))
def call(name, *args):
    from PySide6.QtCore import QObject as _QO
    args = [eng.newQObject(a) if isinstance(a, _QO) else a for a in args]
    return J.property(name).callWithInstance(J, list(args))
def acall(name, *args):
    a = J.property("adapter")
    args = [eng.newQObject(x) if isinstance(x, __import__("PySide6.QtCore").QtCore.QObject) else x for x in args]
    return a.property(name).callWithInstance(a, list(args))
def qcall(name, *args):
    q = J.property("quick")
    return q.property(name).callWithInstance(q, list(args))
def tcall(name, *args):
    t = J.property("tiling")
    return t.property(name).callWithInstance(t, [eng.newQObject(a) if isinstance(a, __import__("PySide6.QtCore").QtCore.QObject) else a for a in args])

wait(300)
cfg("layoutsJson", ""); part_call("layouts", "loadLayouts")
C.setProperty("minimized", False)
for w in (A, B, C): w.setProperty("output", ws.property("scr"))     # all on screen DP-1
setgeo(A, 100, 100, 600, 400); setgeo(B, 800, 100, 600, 400); setgeo(C, 300, 600, 600, 300)
mgr = ws.property("tilingForScreen")
TJ = eng.newQObject(ws)
def root_tile():
    return TJ.property("tilingForScreen").callWithInstance(TJ, [TJ.property("scr")]).property("rootTile")
def kids(t): return [t.property("tiles").property(i) for i in range(t.property("tiles").property("length").toInt())]
def tgeo(t):
    g = t.property("absoluteGeometry").toVariant(); return (round(g.x()), round(g.y()), round(g.width()), round(g.height()))
# the user has an own layout: two halves side by side
r = root_tile(); r.property("split").callWithInstance(r, [1])
user_kids = [tgeo(k) for k in kids(r)]

cfg("tileAnimate", False); cfg("windowGap", 10); cfg("edgeMargin", 0); cfg("tileLayout", "tile")
cfg("snapEnabled", False); cfg("edgeEnabled", False)
cfg("tileKwinTiles", True); cfg("tileEnabled", True); wait(400)
check("tiling mode is on", root.property("tilingMode"))
ws_ = [A, B, C]
check("every window sits in a KWin tile", all(w.property("tile") is not None for w in ws_), [w.property("tile") for w in ws_])
gs = sorted(geo(w) for w in ws_)
# main left (55 %), two stacked right; pad 5 -> 5 px to the screen edge, 10 between
check("windows are where the layout wants them", gs[0][0] == 5 and gs[0][1] == 37 and gs[1][0] == gs[2][0] and abs(gs[1][0] - (gs[0][0] + gs[0][2]) - 10) <= 1, gs)
r = root_tile()
check("the tree is ours now: main | stack", len(kids(r)) == 2 and len(kids(kids(r)[1])) == 2, [tgeo(k) for k in kids(r)])
check("C: your own layout is kept in the settings while ours is in", bool(cfg("kwinTilesSaved")))

# KWin resizes: the user drags the main tile's edge 100 px to the right
main = [w for w in ws_ if geo(w)[0] == 5][0]
others = [w for w in ws_ if w is not main]
left = kids(r)[0]
left.property("resizeByPixels").callWithInstance(left, [100, 0x4])   # Qt.RightEdge
wait(50)
check("KWin moved the neighbours with it", all(geo(o)[0] == geo(main)[0] + geo(main)[2] + 10 for o in others), [geo(main)] + [geo(o) for o in others])
w_after = geo(main)[2]
tcall("schedule"); wait(300)
check("a retile keeps KWin's sizes (same layout, no rebuild)", geo(main)[2] == w_after, (geo(main), w_after))

# "one at a time" can not be done with tiles -> the old way
cfg("tileLayout", "monocle"); wait(400)
check("one at a time: windows placed the old way, out of the tiles", all(w.property("tile") is None for w in ws_) and all(geo(w) == geo(ws_[0]) for w in ws_), [geo(w) for w in ws_])
cfg("tileLayout", "columns"); wait(400)
check("columns: back in tiles", all(w.property("tile") is not None for w in ws_) and len(kids(root_tile())) == 3, (len(kids(root_tile())), [w.property("tile") is not None for w in ws_], [geo(w) for w in ws_], [tgeo(k) for k in kids(root_tile())]))

# a window floats -> it leaves its tile, the others share the screen
J.property("tiling").property("setFloating").callWithInstance(J.property("tiling"), [eng.newQObject(A), True]); wait(400)
check("a floating window leaves its tile", A.property("tile") is None and len(kids(root_tile())) == 2, len(kids(root_tile())))

# setting off -> the user's own layout comes back, windows out of the tiles
cfg("tileKwinTiles", False); wait(400)
r = root_tile()
check("setting off: the user's own layout is back", [tgeo(k) for k in kids(r)] == user_kids, ([tgeo(k) for k in kids(r)], user_kids))
check("setting off: no window left in a tile", all(w.property("tile") is None for w in ws_))
check("C: given back -> nothing kept in the settings any more", not cfg("kwinTilesSaved"), cfg("kwinTilesSaved"))
# E2: a layout that cannot be given back (screen gone) stays saved
kt = J.property("tiling").property("kwin")
kt.setProperty("saved", eng.toScriptValue({"GONE-1": {"leaf": 0, "box": {"x": 0, "y": 0, "width": 10, "height": 10}}}))
kt.property("stop").callWithInstance(kt, []); wait(50)
check("E2: own layout of a missing screen is kept, not thrown away", "GONE-1" in (cfg("kwinTilesSaved") or ""), cfg("kwinTilesSaved"))
kt.setProperty("saved", eng.toScriptValue({})); kt.property("keep").callWithInstance(kt, [])

# Q10.9: our own tree left over from an earlier run (KWin stopped while it was
# there, the saved user layout lost) is not taken for the user's own layout
cfg("tileKwinTiles", True); wait(400)
KT = J.property("tiling").property("kwin")
from PySide6.QtQml import QJSValue as _QJ
KT.setProperty("saved", eng.toScriptValue({})); KT.setProperty("built", eng.toScriptValue({}))
part_call("tiling", "retile"); wait(300)
cfg("tileKwinTiles", False); wait(400)
check("left-over KWin tiles of our own are cleared when tiling stops", len(kids(root_tile())) == 0,
      [tgeo(k) for k in kids(root_tile())])

# no tile API (older KWin) -> the old way, no errors
ws.setProperty("tilingApi", False)
cfg("tileKwinTiles", True); wait(400)
check("without KWin's tile API the old way just works", all(w.property("tile") is None for w in [B, C]) and geo(B) != geo(C))

bad = [e for e in errs if "kirigami" not in e.lower() and "ksvg" not in e.lower() and "aurorae" not in e.lower()]
check("no QML errors", not bad, bad[:5])
print("\n%d/%d checks passed" % (sum(results), len(results)))
