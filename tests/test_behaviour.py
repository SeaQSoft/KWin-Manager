"""R1.2: today's behaviour, frozen before the rebuild (R2/R3). Every drag here
uses lagging steps like a real KWin. A change in any of these is a regression."""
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
from kwinsim import Sim
from PySide6.QtQml import QJSValue as _QJ
sim = Sim(eng, ws, wait)
G = sim.geo
def phase(): return J.property("drag").property("phase").toString()
def path(a, b, n=25):
    return [(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)]
def reset():
    J.property("drag").setProperty("pendingWin", _QJ(_QJ.SpecialValue.NullValue))
    wait(250)
    for w in (A, B, C): w.setProperty("maximized", False); w.setProperty("fullScreen", False)
    A.setProperty("minimized", False); B.setProperty("minimized", False); C.setProperty("minimized", True)
    part_call("snaps", "clear")
    sim.set_geo(A, 400, 300, 800, 500); sim.set_geo(B, 1500, 600, 300, 300); sim.set_geo(C, 1750, 950, 150, 100)
    ws.setProperty("stackingOrder", [C, B, A]); ws.setProperty("activeWindow", A)
    wait(80)
def known(name, ok, info=""):
    """known problem, written down - fixed in the rebuild; does not fail yet"""
    print(("PASS " if ok else "KNOWN ") + name + ("" if ok else "  " + str(info)))
cfg("windowGap", 0); cfg("edgeMargin", 0)
cfg("tileEnabled", False); cfg("swapOwnDepth", True); cfg("swapDepth", 45); cfg("tileAnimate", False)
TITLE = (400, 17)

# ---------------------------------------------------------------- mode 1: edges
reset(); sim.drag(A, path((800, 317), (1, 500)), grab=TITLE, rest=250, lag=True)
check("edge left -> left half", G(A) == (0, 32, 960, 1048), G(A))
reset(); sim.drag(A, path((800, 317), (1918, 500)), grab=TITLE, rest=250, lag=True)
check("edge right -> right half", G(A) == (960, 32, 960, 1048), G(A))
reset(); sim.drag(A, path((800, 317), (1, 33)), grab=TITLE, rest=250, lag=True)
check("corner top-left -> quarter", G(A) == (0, 32, 960, 524), G(A))
reset(); sim.drag(A, path((800, 317), (960, 1)), grab=TITLE, rest=250, lag=True)
check("top edge -> maximized", A.property("maximized") is True, G(A))
reset(); sim.drag(A, path((800, 317), (900, 1079)), grab=TITLE, rest=250, lag=True)
check("bottom edge -> bottom half", G(A) == (0, 556, 1920, 524), G(A))
check("after a snap the window is held for a moment", phase() == "placing", phase())
wait(700)
check("back to idle after every drag", phase() == "idle", phase())

# ---------------------------------------------------------------- mode 1: magnet
reset(); sim.set_geo(B, 1300, 300, 500, 400)
sim.drag(A, path((800, 317), (895, 317), 10), grab=TITLE, rest=150, lag=True)
check("magnet: right edge sticks to the other window", G(A)[0] + G(A)[2] == 1300, G(A))

# ---------------------------------------------------------------- mode 1: swapping
def side_by_side():
    reset(); sim.set_geo(A, 0, 32, 960, 1048); sim.set_geo(B, 960, 32, 960, 1048)
side_by_side()
sim.drag(A, path((300, 50), (700, 60), 10), grab=(300, 18), rest=150, lag=True)
check("swap: a little overlap -> no swap", G(B) == (960, 32, 960, 1048), (G(A), G(B)))
side_by_side()
sim.drag(A, path((300, 50), (1400, 60), 25), grab=(300, 18), rest=150, lag=True)
wait(300)
check("swap: covered enough -> both trade places", G(A) == (960, 32, 960, 1048) and G(B) == (0, 32, 960, 1048), (G(A), G(B)))
side_by_side(); ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(400)
check("swap by key (mode 1)", G(A) == (960, 32, 960, 1048) and G(B) == (0, 32, 960, 1048), (G(A), G(B)))
side_by_side()
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(300)
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(300)
side_by_side(); ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(400)
check("swap by key after mode 2 -> mode 1", G(A)[0] == 960 and G(B)[0] == 0, (G(A), G(B)))

# P1: grabbing a window right after a swap: it is not pulled back
side_by_side(); cfg("tileAnimate", True); cfg("tileAnimMs", 300)
ws.setProperty("activeWindow", A); part_call("commands", "runAction", "KWinManagerSwapRight"); wait(60)
sim.press(A, 1200, 50, (300, 18)); sim.move(A, 700, 400); sim.move(A, 650, 420); wait(500)
check("P1: a window grabbed during a swap glide stays where the user drags it", abs(G(A)[0] - 350) < 5, G(A))
sim.release(A); cfg("tileAnimate", False); wait(300)

# Q8: every swap moves the same way - "Animate windows" decides (in both modes), not the
# tiling animation
def key_swap_samples(win, action):
    ws.setProperty("activeWindow", win); part_call("commands", "runAction", action)
    wait(60); mid = G(win)[0]; wait(450); return mid, G(win)[0]
cfg("tileAnimMs", 300)
side_by_side(); cfg("tileAnimate", True)
mid, end = key_swap_samples(A, "KWinManagerSwapRight")
check("Q8 mode 1: swapping glides (Animate windows on)", 0 < mid < 960 and end == 960, (mid, end))
side_by_side(); cfg("tileAnimate", False)
mid, end = key_swap_samples(A, "KWinManagerSwapRight")
check("Q8 mode 1: swapping jumps with Animate windows off", mid == 960 and end == 960, (mid, end))
cfg("tileAnimate", False); cfg("tileAnimMs", 160); wait(200)

# Q1: only the keys on - a window grabbed right after Meta+Left is not pulled back
OFF = ("snapEnabled", "edgeEnabled", "magnetEnabled", "swapEnabled")
for k in OFF: cfg(k, False)
reset(); ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerLeft"); wait(20)
sim.press(A, 300, 50, (300, 18)); sim.move(A, 900, 300); sim.move(A, 950, 320); wait(400)
check("Q1: keys only - a window grabbed after a key snap stays with the cursor", abs(G(A)[0] - 650) < 5, G(A))
sim.release(A)
for k in OFF: cfg(k, True)
wait(300)

# ---------------------------------------------------------------- awkward cases
side_by_side(); sim.press(A, 300, 50, (300, 18))
for p in path((300, 50), (1400, 60), 20): sim.move(A, *p, lag=True)
sim.close(B); sim.release(A)
check("target closed during the drag: nothing swaps, idle", phase() == "idle" and G(A)[0] > 900, (phase(), G(A)))
sim.reopen(B)
side_by_side(); sim.press(A, 300, 50, (300, 18))
for p in path((300, 50), (1400, 60), 20): sim.move(A, *p, lag=True)
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(150); sim.release(A)
check("mode switch during the drag: drag ends cleanly", phase() == "idle", phase())
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(300)
side_by_side(); w2 = sim.wrapper(A)
ws.setProperty("stackingOrder", [C, B, w2, A])
sim.drag(A, path((300, 50), (340, 70), 5), grab=(300, 18), rest=150, lag=True)
check("a second object of the dragged window is never a swap target", G(B) == (960, 32, 960, 1048), G(B))
reset(); sim.second_screen()
sim.drag(A, path((800, 317), (2700, 400), 50), grab=TITLE, rest=200, lag=True)
check("normal drag over to the second screen", G(A)[0] >= 1920, G(A))
reset(); sim.set_geo(B, 1300, 300, 500, 400)
sim.drag(A, [(800, 317), (1200, 330), (2700, 400)], grab=TITLE, rest=200, lag=True)
check("fast fling past a window to the second screen", G(A)[0] >= 1920, G(A))
# Q7: the cursor goes to the other screen while a preview shows: the box jumps
# with the overlay at once - nothing glides across the screen
box = root.findChildren(_QI, "previewBox")[0]
part_call("screen", "refreshScreen", eng.newQObject(sim.screen(1))); wait(30)
part_call("preview", "want", "edge", eng.toScriptValue({"x": 100, "y": 100, "width": 500, "height": 400}))
wait(250)
part_call("screen", "refreshScreen", eng.newQObject(sim.screen(2))); wait(20)
x_now = box.property("x"); wait(200)
check("Q7: screen change - the preview does not glide", x_now == 100 - 1920 and box.property("x") == x_now,
      (x_now, box.property("x")))
part_call("preview", "drop", "edge"); part_call("screen", "refreshScreen", eng.newQObject(sim.screen(1))); wait(200)
sim.no_second_screen()
check("second screen unplugged while in use: back to the first screen", root.property("areaGeo").x() == 0, root.property("areaGeo"))

# ---------------------------------------------------------------- mode 2
reset(); sim.set_geo(B, 1300, 300, 500, 400)
cfg("tileEnabled", True); cfg("tileMode", True); wait(400)
left = [w for w in (A, B) if G(w)[0] == 0][0]; right = B if left is A else A
before = (G(left), G(right))
sim.drag(left, path((300, 50), (1500, 300), 25), grab=(300, 18), rest=150, lag=True); wait(300)
check("mode 2: drop onto the other tile swaps", G(left) == before[1] and G(right) == before[0], (before, G(left), G(right)))
ws.setProperty("activeWindow", left)
part_call("commands", "runAction", "KWinManagerSwapLeft"); wait(300)
check("mode 2: swap by key", G(left) == before[0], G(left))
ws.setProperty("activeWindow", left); g0 = (G(left), G(right))
part_call("commands", "runAction", "KWinManagerRight"); wait(300)
check("mode 2: the snapping arrow keys do not swap (only the swap keys do)", (G(left), G(right)) == g0,
      (g0, G(left), G(right)))
cfg("tileAnimMs", 300); cfg("tileAnimate", True)
x0 = G(left)[0]; mid, end = key_swap_samples(left, "KWinManagerSwapRight" if x0 == 0 else "KWinManagerSwapLeft")
check("Q8 mode 2: swapping glides (Animate windows on)", min(x0, end) < mid < max(x0, end) and end != x0,
      (x0, mid, end))
cfg("tileAnimate", False)
x0 = G(left)[0]; mid, end = key_swap_samples(left, "KWinManagerSwapRight" if x0 == 0 else "KWinManagerSwapLeft")
check("Q8 mode 2: swapping jumps with Animate windows off", mid == end and end != x0,
      (x0, mid, end))
cfg("swapAnimate", True); cfg("tileAnimate", False); cfg("tileAnimMs", 160); wait(200)
cfg("tileMode", False); wait(300)
# with KWin's own tiles: back in mode 1 no window may stay in a KWin tile
reset(); sim.set_geo(B, 1300, 300, 500, 400)
cfg("tileKwinTiles", True); cfg("tileEnabled", True); cfg("tileMode", True); wait(500)
cfg("tileMode", False); wait(400)
check("KWin tiles: back in mode 1 no window is left in a tile", A.property("tile") is None and B.property("tile") is None, (A.property("tile"), B.property("tile")))
side_by_side(); ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(500)
check("KWin tiles: swap by key after mode 2 -> mode 1", G(A)[0] == 960 and G(B)[0] == 0, (G(A), G(B)))
cfg("tileKwinTiles", False)
# a KWin that puts the windows back into their tiles once more
side_by_side()
root_tile = ws.property("tilingForScreen").call([None]) if False else None
jw = eng.newQObject(ws); tm = jw.property("tilingForScreen").callWithInstance(jw, [eng.newQObject(ws.property("scr"))])
rt = tm.property("rootTile").toQObject()
J2 = eng.newQObject(rt); J2.property("split").callWithInstance(J2, [1]); wait(50)
kids = rt.property("tiles"); kids = kids.toVariant() if hasattr(kids, "toVariant") else kids
A.setProperty("tile", kids[0]); B.setProperty("tile", kids[1]); wait(50)
A.setProperty("holdTile", 1); B.setProperty("holdTile", 1)
ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(800)
check("windows KWin puts back into a tile once still end up swapped and out of the tiles", G(A)[0] >= 900 and G(B)[0] == 0 and A.property("tile") is None and B.property("tile") is None, (G(A), G(B), A.property("tile"), B.property("tile")))
A.setProperty("holdTile", 0); B.setProperty("holdTile", 0); A.setProperty("tile", None); B.setProperty("tile", None)

bad = [e for e in errs if "kirigami" not in e.lower() and "ksvg" not in e.lower()]
check("no QML errors", not bad, bad[:5])
print("\n%d/%d checks passed" % (sum(results), len(results)))
sys.exit(0 if all(results) else 1)
