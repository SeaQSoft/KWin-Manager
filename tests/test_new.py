"""Automatic tiling, the two modes, swapping windows (drag, keys, border button) and the quick settings."""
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
_other = ws.property("otherLog"); _other = _other.toVariant() if hasattr(_other, "toVariant") else _other
check("E2: fresh install (no old script in kwinrc) -> kwinrc and KWin left alone", not any("unloadScript" in o for o in (_other or [])), _other)
cfg("layoutsJson", ""); part_call("layouts", "loadLayouts")
C.setProperty("minimized", False)
setgeo(A, 100, 100, 600, 400); setgeo(B, 800, 100, 600, 400); setgeo(C, 300, 600, 600, 300)

# ---------------------------------------------------------------- modes
cfg("tileAnimate", False); cfg("swapAnimate", False)   # positions are checked right away
cfg("tileEnabled", True); wait(150)
check("modes: tiling on + snap bar on -> mode 1 stays active", not root.property("tilingMode") and root.property("snapOn"))
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(150)
check("modes: the mode key switches to mode 2", root.property("tilingMode") and not root.property("snapOn") and not root.property("edgeOn"))
# ---------------------------------------------------------------- tiling
# stacking order is [C, B, A] -> tiling order C, B, A
check("tiling: main window takes 55 % on the left", geo(C) == (0, 32, 1056, 1048), geo(C))
check("tiling: the others are stacked on the right", geo(B) == (1056, 32, 864, 524) and geo(A) == (1056, 556, 864, 524), (geo(B), geo(A)))
cfg("windowGap", 10); cfg("edgeMargin", 8); wait(150)
check("tiling: gaps and margin", geo(C) == (8, 40, 1042, 1032) and geo(B) == (1060, 40, 852, 511), (geo(C), geo(B)))
cfg("windowGap", 0); cfg("edgeMargin", 0)
cfg("tileLayout", "columns"); wait(150)
check("tiling: columns layout", geo(C) == (0, 32, 640, 1048) and geo(B) == (640, 32, 640, 1048) and geo(A) == (1280, 32, 640, 1048), (geo(C), geo(B), geo(A)))
cfg("tileLayout", "tile"); wait(150)
B.setProperty("minimized", True); wait(150)
check("tiling: a minimized window leaves, the others fill up", geo(C) == (0, 32, 1056, 1048) and geo(A) == (1056, 32, 864, 1048), (geo(C), geo(A)))
B.setProperty("minimized", False); wait(150)
check("tiling: it comes back into its place", geo(B) == (1056, 32, 864, 524), geo(B))
# promote A to main
ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerTileMain"); wait(100)
check("tiling: make main window by key", geo(A) == (0, 32, 1056, 1048) and geo(C)[0] == 1056, (geo(A), geo(C)))
# float A
part_call("commands", "runAction", "KWinManagerTileFloat"); wait(150)
check("tiling: floating window leaves the tiling", geo(A) == (384, 216, 1152, 681) and geo(B) == (0, 32, 1056, 1048) and geo(C) == (1056, 32, 864, 1048), (geo(A), geo(B), geo(C)))
part_call("commands", "runAction", "KWinManagerTileFloat"); wait(150)
check("tiling: and joins again", geo(A)[0] in (0, 1056), geo(A))
# grow main
before = cfg("tileRatio")
part_call("commands", "runAction", "KWinManagerTileGrow"); wait(150)
check("tiling: main area bigger by key", cfg("tileRatio") == before + 5, cfg("tileRatio"))
part_call("commands", "runAction", "KWinManagerTileShrink"); wait(150)
# hand resize of the main window changes the ratio
main = [w for w in (A, B, C) if geo(w)[0] == 0][0]
main.setProperty("move", False); main.setProperty("resize", True)
main.interactiveMoveResizeStarted.emit(); wait(20)
setgeo(main, 0, 32, 1200, 1048); main.interactiveMoveResizeStepped.emit(main.property("frameGeometry")); wait(60)
others = [w for w in (A, B, C) if w is not main]
check("tiling: the others follow live while resizing", all(geo(w)[0] == 1200 for w in others), [geo(w) for w in others])
main.setProperty("resize", False); main.interactiveMoveResizeFinished.emit(); wait(200)
check("tiling: resizing the main window keeps the new size", cfg("tileRatio") == 63 and geo(main)[2] == 1210, (cfg("tileRatio"), geo(main)))
cfg("tileRatio", 55); wait(150)
# drag a tiled window onto another one -> they swap
order_before = [geo(A), geo(B), geo(C)]
def drag(w, pts, grab=(300, 17), rest=380):
    w.setProperty("move", True)
    ws.setProperty("cursorPos", QPoint(*pts[0]))
    w.interactiveMoveResizeStarted.emit(); wait(30)
    for (x, y) in pts[1:]:
        g = geo(w); setgeo(w, x - grab[0], y - grab[1], g[2], g[3])
        ws.setProperty("cursorPos", QPoint(x, y)); w.interactiveMoveResizeStepped.emit(w.property("frameGeometry")); wait(30)
    wait(rest)
    w.setProperty("move", False); w.interactiveMoveResizeFinished.emit(); wait(200)
main = [w for w in (A, B, C) if geo(w)[0] == 0][0]
top = [w for w in (A, B, C) if geo(w) == (1056, 32, 864, 524)][0]
ovl = ws.property("overlayWin")
ws.setProperty("stackingOrder", [C, B, A, ovl])     # our overlay on top, like in KWin
drag(main, [(400, 50), (900, 200), (1400, 250)])
ws.setProperty("stackingOrder", [C, B, A])
check("tiling: dropping a tiled window on another swaps them", geo(main) == (1056, 32, 864, 524) and geo(top) == (0, 32, 1056, 1048), (geo(main), geo(top)))
# while tiling (no snap bar, no swap preview) the see-through overlay stays hidden
cfg("swapPreview", False); wait(400)   # the last drag's overlay closes first
main.setProperty("move", True); ws.setProperty("cursorPos", QPoint(1400, 50))
main.interactiveMoveResizeStarted.emit(); wait(30)
ws.setProperty("cursorPos", QPoint(1300, 300)); main.interactiveMoveResizeStepped.emit(main.property("frameGeometry")); wait(30)
check("speed: no overlay window while dragging in tiling mode", not J.property("overlayDialog").property("visible").toBool())
cfg("swapPreview", True)
main.setProperty("move", False); main.interactiveMoveResizeFinished.emit(); wait(250)
# with "drop onto another window" switched off, tiling does not swap either
cfg("swapDrag", False)
pos = (geo(main), geo(top))
ws.setProperty("stackingOrder", [C, B, A, ovl])
drag(main, [(1400, 50), (300, 300), (400, 400)])
ws.setProperty("stackingOrder", [C, B, A])
wait(250)
check("hotfix: in tiling mode the switch is respected", (geo(main), geo(top)) == pos, ((geo(main), geo(top)), pos))
cfg("swapDrag", True)
# dropping in empty space puts it back
drag(main, [(1400, 50), (1300, 300), (1500, 400), (1700, 300)])
check("tiling: dropping elsewhere puts it back", geo(main) == (1056, 32, 864, 524), geo(main))
# main area on the right
cfg("tileFlip", True); wait(150)
ws3 = sorted([geo(A), geo(B), geo(C)])
check("tiling: main area on the right", ws3[-1] == (864, 32, 1056, 1048) and ws3[0][0] == 0, ws3)
cfg("tileFlip", False); wait(150)
# a single window, 60 % wide
B.setProperty("minimized", True); C.setProperty("minimized", True); wait(150)
cfg("tileSingleWidth", 60); wait(150)
check("tiling: a single window can stay centered", geo(A) == (384, 32, 1152, 1048), geo(A))
cfg("tileSingleWidth", 100)
B.setProperty("minimized", False); C.setProperty("minimized", False); wait(150)
# layout by number of windows
cfg("tileRules", '[{"n":2,"l":"columns"},{"n":3,"l":"rows"}]'); cfg("tileRulesOn", True); wait(150)
check("tiling: rule for 3 windows (rows)", sorted(g[3] for g in (geo(A), geo(B), geo(C))) == [349, 349, 350], (geo(A), geo(B), geo(C)))
C.setProperty("minimized", True); wait(150)
check("tiling: rule for 2 windows (columns)", sorted([geo(A), geo(B)]) == [(0, 32, 960, 1048), (960, 32, 960, 1048)], (geo(A), geo(B)))
C.setProperty("minimized", False); cfg("tileRulesOn", False); wait(150)
# an own layout from the layout builder
part_call("layouts", "saveLayouts"); own = None
import json as _j
for o in _j.loads(cfg("layoutsJson") or "[]") or []:
    t = _j.loads(o["tree"]) if isinstance(o.get("tree"), str) else o["tree"]
    if t.get("t") == "s":
        def cnt(n): return 1 if n.get("t") != "s" else cnt(n["a"]) + cnt(n["b"])
        if cnt(t) == 3: own = o["name"]; break
cfg("tileLayout", "zones:" + own); wait(150)
rs = [geo(A), geo(B), geo(C)]
def overlap(a, b): return a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and a[1] < b[1] + b[3] and b[1] < a[1] + a[3]
check("tiling: own layout places all windows without overlap", len(set(rs)) == 3 and not any(overlap(rs[i], rs[j]) for i in range(3) for j in range(i + 1, 3)) and sum(r[2] * r[3] for r in rs) > 1900 * 1040, (own, rs))
# own layouts are known by a fixed id: renaming keeps them in use
# (settings from before: layouts without id, referenced by name)
old = _j.loads(cfg("layoutsJson"))
for o in old: o.pop("uid", None)
cfg("layoutsJson", _j.dumps(old)); part_call("layouts", "loadLayouts"); wait(100)
uid = None
for o in _j.loads(cfg("layoutsJson") or "[]"):
    if o["name"] == own: uid = o.get("uid")
check("C: own layouts have a fixed id, old name references move to it", bool(uid) and cfg("tileLayout") == "zones:" + uid, (uid, cfg("tileLayout")))
m = J.property("layoutModel")
for i in range(m.property("count").toInt()):
    if m.property("get").callWithInstance(m, [i]).property("uid").toString() == uid:
        m.property("setProperty").callWithInstance(m, [i, "name", "Renamed"])
part_call("layouts", "saveLayouts"); part_call("tiling", "retile") if False else None
wait(150)
check("C: a renamed own layout stays the tiling layout", tcall("zonesOf", "zones:" + uid) is not None and cfg("tileLayout") == "zones:" + uid)
cfg("tileLayout", "tile"); wait(150)
# a closed window lingers in the stacking order (close animation): no gap
ws.closeWin(B); wait(150)
check("tiling: closing a window leaves no gap", sorted([geo(A), geo(C)]) == [(0, 32, 1056, 1048), (1056, 32, 864, 1048)], (geo(A), geo(C)))
ws.addWin(B); wait(150)
check("tiling: an opened window joins", sorted([geo(A), geo(B), geo(C)])[-1][3] == 524, (geo(A), geo(B), geo(C)))
# animation: windows glide
cfg("tileAnimate", True); cfg("tileAnimMs", 300)
cfg("tileLayout", "columns"); wait(90)
mid = [geo(A), geo(B), geo(C)]
wait(450)
end = sorted([geo(A), geo(B), geo(C)])
check("tiling: animated – halfway somewhere between", sorted(mid) != end, mid)
check("tiling: animated – lands exactly", end == [(0, 32, 640, 1048), (640, 32, 640, 1048), (1280, 32, 640, 1048)], end)
cfg("tileAnimate", False); cfg("tileLayout", "tile"); wait(150)
# Q10.2: an error in the middle of arranging never leaves the tiler stuck
ws.setProperty("clientAreaBroken", True)
try: tcall("retile")
except Exception: pass
ws.setProperty("clientAreaBroken", False); wait(50)
check("tiling: an error while arranging does not leave it stuck", J.property("tiling").property("applying").toBool() is False)
part_call("commands", "runAction", "KWinManagerTileCycle"); wait(150)
check("tiling: next layout by key", cfg("tileLayout") == "centered", cfg("tileLayout"))
cfg("tileLayout", "tile")
# N1: taken out by hand -> asked whether the app should always float
cfg("tileFloatApps", ""); wait(100)
fa = J.property("floatAsk")
ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerTileFloat"); wait(150)
check("N1: floating a window by key asks about its app", fa.property("visible").toBool() and fa.property("appClass").toString() == "kate", fa.property("appClass").toString())
fa.property("close").callWithInstance(fa, []); wait(50)
check("N1: 'only this time' remembers nothing", cfg("tileFloatApps") == "", cfg("tileFloatApps"))
part_call("commands", "runAction", "KWinManagerTileFloat"); wait(150)      # back into the tiling
part_call("commands", "runAction", "KWinManagerTileFloat"); wait(150)      # out again: asked again
fa.property("always").callWithInstance(fa, ["kate"]); fa.property("close").callWithInstance(fa, []); wait(100)
check("N1: 'always for this app' puts it on the list", "kate" in cfg("tileFloatApps"), cfg("tileFloatApps"))
check("N1: an app on the list is not tiled any more", not tcall("tileable", A).toBool())
part_call("commands", "runAction", "KWinManagerTileFloat"); wait(150)
check("N1: no question for an app that always floats", not fa.property("visible").toBool())
cfg("tileFloatApps", ""); wait(150)
# E2: windows of another activity take no part
ws.setProperty("currentActivity", "a1")
A.setProperty("activities", ["a1"]); B.setProperty("activities", ["a1"]); C.setProperty("activities", ["a2"])
tcall("retile"); wait(150)
check("E2: a window of another activity is not tiled", not tcall("tileable", C).toBool() and tcall("tileable", A).toBool())
check("E2: the other windows share the screen without it", sorted([geo(A)[2], geo(B)[2]]) != [1920, 1920] and geo(A)[0] != geo(B)[0], (geo(A), geo(B)))
for w in (A, B, C): w.setProperty("activities", [])
ws.setProperty("currentActivity", ""); tcall("retile"); wait(150)
cfg("tileEnabled", False); wait(100)

# ---------------------------------------------------------------- swapping (free windows)
check("own sensitivity in mode 1 is on by default", cfg("swapOwnDepth") is True)
cfg("swapOwnDepth", False)    # the checks below: mode 1 working like mode 2
setgeo(A, 0, 32, 960, 1048); setgeo(B, 960, 32, 960, 524); setgeo(C, 960, 556, 960, 524)
ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(120)
check("swap by key: left window trades with the right one", geo(A) in ((960, 32, 960, 524), (960, 556, 960, 524)) and geo(A)[0] == 960, (geo(A), geo(B), geo(C)))
setgeo(A, 0, 32, 960, 1048); setgeo(B, 960, 32, 960, 524); setgeo(C, 960, 556, 960, 524)
ws.setProperty("activeWindow", B)
part_call("commands", "runAction", "KWinManagerSwapDown"); wait(120)
check("swap by key: up and down", geo(B) == (960, 556, 960, 524) and geo(C) == (960, 32, 960, 524), (geo(B), geo(C)))
setgeo(A, 0, 32, 960, 1048); setgeo(B, 960, 32, 960, 524); setgeo(C, 960, 556, 960, 524)
# drop A over the edge part of B: no swap (free placement stays possible)
drag(A, [(300, 50), (1000, 100), (1000, 80)], grab=(300, 18), rest=0)
check("mode 1 like mode 2: letting go over its title bar swaps at once", geo(A) == (960, 32, 960, 524) and geo(B) == (0, 32, 960, 1048), (geo(A), geo(B)))
# windows a few pixels off a half land exactly on the half
setgeo(A, 12, 44, 940, 1030); setgeo(B, 975, 40, 930, 515)
drag(A, [(300, 50), (1400, 300), (1450, 320)], grab=(300, 18))
check("swap lands cleanly on the halves/quarters", geo(A) == (960, 32, 960, 524) and geo(B) == (0, 32, 960, 1048), (geo(A), geo(B)))
setgeo(A, 0, 32, 960, 1048); setgeo(B, 960, 32, 960, 524)
# mode 1 with its own sensitivity: the window has to cover enough of the other one
cfg("swapOwnDepth", True); cfg("swapDepth", 60); cfg("magnetEnabled", False)
setgeo(A, 0, 32, 960, 1048); setgeo(B, 960, 32, 960, 524); setgeo(C, 1700, 900, 200, 150)
drag(A, [(300, 50), (800, 100), (850, 80)], grab=(300, 18))
check("own sensitivity: only a little overlap -> no swap", geo(B) == (960, 32, 960, 524), (geo(A), geo(B)))
setgeo(A, 0, 32, 960, 1048)
drag(A, [(300, 50), (1100, 80), (1300, 60)], grab=(300, 18))
check("own sensitivity: covered enough -> swap", geo(B) == (0, 32, 960, 1048), (geo(A), geo(B)))
# the preview only once the overlap is reached
cfg("swapDepth", 30); cfg("magnetEnabled", True)
setgeo(A, 0, 32, 958, 1048); setgeo(B, 1100, 200, 962, 830); setgeo(C, 1700, 900, 200, 150)
ws.setProperty("stackingOrder", [C, A, B])
B.setProperty("move", True); ws.setProperty("cursorPos", QPoint(1200, 215)); B.interactiveMoveResizeStarted.emit(); wait(30)
early = []
for x in range(1200, 800, -20):
    g = geo(B); setgeo(B, x - 100, 200, g[2], g[3]); ws.setProperty("cursorPos", QPoint(x, 215)); B.interactiveMoveResizeStepped.emit(B.property("frameGeometry")); wait(20)
    if J.property("swap").property("swapTarget").toVariant(): early.append(x)
B.setProperty("move", False); B.interactiveMoveResizeFinished.emit(); wait(200)
check("own sensitivity: no preview/target before the overlap is reached", not early and geo(A) == (0, 32, 958, 1048), (early, geo(A)))
# a swap leaves no thin gap at the screen edges
cfg("swapOwnDepth", False); setgeo(A, 0, 32, 1262, 1048); setgeo(B, 1272, 42, 640, 1030)
ws.setProperty("stackingOrder", [C, A, B]); ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(150)
check("swap: no gap at the top or the side afterwards", geo(A) == (1272, 32, 648, 1048) and geo(B)[1] == 32, (geo(A), geo(B)))
ws.setProperty("stackingOrder", [A, B, C])
cfg("swapDepth", 45); cfg("magnetEnabled", True); cfg("swapOwnDepth", False)
place() if "place" in dir() else None
setgeo(A, 0, 32, 960, 1048); setgeo(B, 960, 32, 960, 524); setgeo(C, 960, 556, 960, 524)
setgeo(A, 0, 32, 960, 1048)
A.setProperty("move", True); ws.setProperty("cursorPos", QPoint(300, 50)); A.interactiveMoveResizeStarted.emit(); wait(30)
for (x, y) in [(1200, 200), (1440, 290)]:
    g = geo(A); setgeo(A, x - 300, y - 18, g[2], g[3]); ws.setProperty("cursorPos", QPoint(x, y)); A.interactiveMoveResizeStepped.emit(A.property("frameGeometry")); wait(30)
wait(60)
check("swap by drag: the target is there the moment a swap is possible", J.property("swap").property("swapTarget").toVariant() is not None)
cfg("swapPreview", True); part_call("swap", "showPreview"); wait(50)
check("swap by drag: with the preview on it shows the target, without arrows", root.property("previewVisible") and J.property("swap").property("swapTarget").toVariant() is not None)
cfg("swapPreview", False)
A.setProperty("move", False); A.interactiveMoveResizeFinished.emit(); wait(200)
# held over the other window: laid on top, no swap; quick: swap as before
def holdover(ms, back=False):
    setgeo(A, 0, 32, 960, 1048); setgeo(B, 960, 32, 960, 524); setgeo(C, 960, 556, 960, 524)
    A.setProperty("move", True); ws.setProperty("cursorPos", QPoint(300, 50)); A.interactiveMoveResizeStarted.emit(); wait(30)
    pts = [(1200, 200), (1440, 290)] + ([(500, 600), (1440, 290)] if back else [])
    for i, (x, y) in enumerate(pts):
        g = geo(A); setgeo(A, x - 300, y - 18, g[2], g[3]); ws.setProperty("cursorPos", QPoint(x, y)); A.interactiveMoveResizeStepped.emit(A.property("frameGeometry"))
        wait(ms if i == 1 else 30)
    A.setProperty("move", False); A.interactiveMoveResizeFinished.emit(); wait(250)
cfg("swapHoldOff", True); cfg("swapHoldMs", 400); cfg("magnetEnabled", False)
holdover(900)
check("swap: held over B -> laid on top, no swap", geo(B) == (960, 32, 960, 524) and geo(A) == (1140, 272, 960, 1048), (geo(A), geo(B)))
holdover(60)
check("swap: quick drop -> swaps", geo(B) == (0, 32, 960, 1048), (geo(A), geo(B)))
holdover(900, back=True)
check("swap: left B and came back -> may swap again", geo(B) == (0, 32, 960, 1048), (geo(A), geo(B)))
cfg("swapHoldOff", False)
holdover(900)
check("swap: hold switch off -> swaps after any time", geo(B) == (0, 32, 960, 1048), (geo(A), geo(B)))
cfg("swapHoldOff", True); cfg("swapHoldMs", 700); cfg("magnetEnabled", True)
check("swap by drag: dropped window takes the other place", geo(A) == (960, 32, 960, 524), geo(A))
check("swap by drag: the other one goes where the first one was", geo(B) == (0, 32, 960, 1048), geo(B))

# ---- hotfix 2.3.6
def place():
    setgeo(A, 0, 32, 960, 1048); setgeo(B, 960, 32, 960, 524); setgeo(C, 960, 556, 960, 524)
place()
check("swap preview is off by default", cfg("swapPreview") is False or cfg("swapPreview") == False)
drag(A, [(300, 50), (1200, 200), (1440, 290)], grab=(300, 18))
check("hotfix: preview off -> nothing shown, swap still works", geo(A) == (960, 32, 960, 524) and geo(B) == (0, 32, 960, 1048), (geo(A), geo(B)))
place()
drag(A, [(300, 50), (1200, 200), (1440, 290)], grab=(300, 18), rest=0)
check("A1: letting go over the middle swaps at once (no waiting)", geo(A) == (960, 32, 960, 524) and geo(B) == (0, 32, 960, 1048), (geo(A), geo(B)))
place()
drag(A, [(300, 50), (320, 60)], grab=(300, 18), rest=0)
check("A1: hardly moved -> no swap", geo(B) == (960, 32, 960, 524), geo(B))
place()
# KWin hands out a different object for the same screen: still the same screen
from PySide6.QtQml import QQmlComponent
comp = QQmlComponent(eng); comp.setData(b'import QtQuick; QtObject { property string name: "DP-1"; property rect geometry: Qt.rect(0, 0, 1920, 1080) }', QUrl())
other_obj = comp.create()
B.setProperty("output", other_obj); A.setProperty("output", ws.property("scr"))
drag(A, [(300, 50), (1200, 200), (1440, 290)], grab=(300, 18))
check("A1: same screen as another object -> swaps", geo(A) == (960, 32, 960, 524), (geo(A), geo(B)))
B.setProperty("output", None); A.setProperty("output", None)
place()
# a hidden window lies where nothing is visible
C.setProperty("hidden", True); setgeo(C, 1000, 600, 800, 400)
drag(A, [(300, 50), (1100, 700), (1400, 800)], grab=(300, 18))
check("hotfix: hidden windows are no target", geo(C) == (1000, 600, 800, 400), geo(C))
C.setProperty("hidden", False)
# swap by key never picks a hidden window, even a nearer one
place(); C.setProperty("hidden", True); setgeo(C, 960, 300, 960, 400)
ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(120)
check("B: swap by key skips hidden windows, both visible ones move", geo(A) == (960, 32, 960, 524) and geo(B) == (0, 32, 960, 1048) and geo(C) == (960, 300, 960, 400), (geo(A), geo(B), geo(C)))
C.setProperty("hidden", False)
# a swap glides when "Animate swapping" is on
place(); setgeo(C, 1700, 900, 200, 150); cfg("tileAnimate", True); cfg("tileAnimMs", 300)
ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(90)
mid = geo(B)[0]
wait(500)
check("mode 1: swap glides (Animate windows on)", 0 < mid < 960 and geo(B) == (0, 32, 960, 1048) and geo(A)[0] == 960, (mid, geo(A), geo(B)))
cfg("tileAnimMs", 160); cfg("tileAnimate", False); wait(300)
# swap by key takes the window you see, not one hidden behind it
place(); setgeo(C, 970, 200, 300, 300)
ws.setProperty("stackingOrder", [C, A, B])     # C lies behind B
ws.setProperty("activeWindow", A)
part_call("commands", "runAction", "KWinManagerSwapRight"); wait(120)
check("key swap: the visible neighbour trades places, not one behind it", geo(B) == (0, 32, 960, 1048) and geo(C) == (970, 200, 300, 300), (geo(A), geo(B), geo(C)))
ws.setProperty("stackingOrder", [A, B, C])
# a window lying on top of another one is not swapped with it
place(); setgeo(B, 300, 200, 1000, 700); setgeo(A, 500, 300, 600, 400); setgeo(C, 1700, 900, 200, 150)
ws.setProperty("stackingOrder", [C, B, A])
drag(A, [(800, 318), (850, 500), (800, 560)], grab=(300, 18))
check("B: stacked windows are not swapped", geo(B) == (300, 200, 1000, 700), (geo(A), geo(B)))
ws.setProperty("stackingOrder", [A, B, C])
place()
# a second object for the same window (another wrapper) must not become the target
ws.setProperty("stackingOrder", [B, C, A])
setgeo(A, 0, 32, 960, 1048)
drag(A, [(300, 50), (330, 60), (350, 70)], grab=(300, 18))
check("hotfix: a short wiggle never swaps (window never targets itself)", geo(B) == (960, 32, 960, 524) and geo(C) == (960, 556, 960, 524), (geo(B), geo(C)))
place()
B.setProperty("maximized", True); setgeo(B, 0, 32, 1920, 1048)
ws.setProperty("stackingOrder", [B, A])
setgeo(A, 400, 300, 600, 400)
drag(A, [(700, 318), (900, 500), (1200, 600)], grab=(300, 18))
check("hotfix: a maximized window is no target (no 'fullscreen' jump)", geo(A)[2] == 600 and geo(B) == (0, 32, 1920, 1048), (geo(A), geo(B)))
B.setProperty("maximized", False); ws.setProperty("stackingOrder", [C, B, A])
place()


# ---------------------------------------------------------------- modes (2)
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(150)
check("modes: the key switches back to mode 1", not root.property("tilingMode") and root.property("snapOn"))
cfg("tileEnabled", False); cfg("tileMode", False); wait(50)
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(50)
check("modes: without tiling the key does nothing", not cfg("tileMode") and not root.property("tilingMode"))
cfg("tileEnabled", True); cfg("snapEnabled", False); cfg("edgeEnabled", False); wait(50)
check("modes: snap bar and edges off -> tiling runs alone", root.property("tilingMode") and not root.property("modesAvailable"))
cfg("snapEnabled", True); cfg("edgeEnabled", True); cfg("tileEnabled", False); wait(50)

# ---------------------------------------------------------------- quick settings
KW = CFG + "/kwinrc"
def kwinrc(body):
    open(KW, "w").write("[Script-kwinmanager]\n" + body)
kwinrc("")
cfg("lastQuick", ""); cfg("lastOpenCount", -1); wait(600); J.property("quick").setProperty("quickPending", QJSValue(QJSValue.SpecialValue.NullValue))
check("quick: first look only records", qcall("pollQuick").toBool() is False and cfg("snapEnabled"))
kwinrc("SnapEnabled=false\nTileEnabled=true\nTileMode=true\n")
J.property("quick").setProperty("quickPending", QJSValue(QJSValue.SpecialValue.NullValue)); qcall("pollQuick"); wait(50)
check("quick: changed values are taken over", (not cfg("snapEnabled")) and cfg("tileEnabled") and cfg("tileMode"))
cfg("snapEnabled", True); wait(600)
qcall("pollQuick")
check("quick: an unchanged stale value does not undo the editor", cfg("snapEnabled"))
kwinrc("SnapEnabled=false\nTileEnabled=true\nTileMode=true\nOpenCounter=1\n")
J.property("quick").setProperty("quickPending", QJSValue(QJSValue.SpecialValue.NullValue))
check("quick: the button opens the editor", qcall("pollQuick").toBool() is True)
check("quick: only once per click", qcall("pollQuick").toBool() is False)
os.remove(KW)
cfg("tileEnabled", False); cfg("tileMode", False)

# ---------------------------------------------------------------- 2.2.2
# no swap button while tiling
cfg("tileEnabled", True); wait(100)
if not root.property("tilingMode"): part_call("commands", "runAction", "KWinManagerModeSwitch")
wait(200)
# keep the quick-settings poll quiet: kwinrc says the same
kwinrc("ThemeMode=0\nSnapEnabled=%s\nEdgeEnabled=%s\nMagnetEnabled=%s\nKeysEnabled=%s\nSwapEnabled=%s\nTileEnabled=true\nTileMode=true\n" % tuple(str(bool(cfg(k))).lower() for k in ("snapEnabled", "edgeEnabled", "magnetEnabled", "keysEnabled", "swapEnabled")))
J.property("quick").setProperty("quickPending", QJSValue(QJSValue.SpecialValue.NullValue)); qcall("pollQuick"); wait(100)
# size changes at once, only the position glides
cfg("tileAnimate", True); cfg("tileAnimMs", 300)
cfg("tileLayout", "columns"); wait(150)
cfg("tileLayout", "tile"); wait(40)
sizes = sorted((geo(w)[2], geo(w)[3]) for w in (A, B, C))
xs = sorted(geo(w)[0] for w in (A, B, C))
check("animation: positions still on their way", root.property("tilingMode") and xs != [0, 1056, 1056], xs)
check("animation: sizes are final right away", sizes == [(864, 524), (864, 524), (1056, 1048)], sizes)
wait(450)
check("animation: lands exactly", sorted(geo(w) for w in (A, B, C)) == [(0, 32, 1056, 1048), (1056, 32, 864, 524), (1056, 556, 864, 524)])
# a window restored from the taskbar is set at once (no glide, no flicker)
B.setProperty("minimized", True); wait(450)
setgeo(B, 500, 500, 400, 300)          # where KWin brings it back
B.setProperty("minimized", False); wait(60)
gB = geo(B)
check("animation: restored window sits in place at once", gB in ((1056, 32, 864, 524), (1056, 556, 864, 524)), gB)
wait(400)
cfg("tileAnimate", False); cfg("tileMode", False); cfg("tileEnabled", False); wait(150); os.remove(KW)
# the mode key moves from Ctrl+Alt+Space to Ctrl+Alt+A once
tbl = ws.property("shortcutTable").toVariant() if hasattr(ws.property("shortcutTable"), "toVariant") else ws.property("shortcutTable")
CA = 0x04000000 | 0x08000000
tbl["kwin/KWinManagerModeSwitch"] = [CA | 0x20]; tbl["kwin/KWinManagerTileToggle"] = [CA | 0x41]
ws.setProperty("shortcutTable", tbl)
cfg("keysVersion", 0); qcall("migrateKeys"); wait(500)
tbl = ws.property("shortcutTable"); tbl = tbl.toVariant() if hasattr(tbl, "toVariant") else tbl
check("keys: mode switch moves to Ctrl+Alt+A", tbl.get("kwin/KWinManagerModeSwitch") == [CA | 0x41] and not tbl.get("kwin/KWinManagerTileToggle"), (tbl.get("kwin/KWinManagerModeSwitch"), tbl.get("kwin/KWinManagerTileToggle")))
check("keys: only once", cfg("keysVersion") == 2)
tbl["kwin/KWinManagerModeSwitch"] = [CA | 0x4d]; ws.setProperty("shortcutTable", tbl)
cfg("keysVersion", 0); qcall("migrateKeys"); wait(500)
tbl = ws.property("shortcutTable"); tbl = tbl.toVariant() if hasattr(tbl, "toVariant") else tbl
check("keys: an own mode key stays", tbl.get("kwin/KWinManagerModeSwitch") == [CA | 0x4d])
check("quick: the mode key text is the real one", qcall("modeKeyText").toString() == "Ctrl+Alt+M", qcall("modeKeyText").toString())

# an app window whose title starts with KWin Manager is a normal window
C.setProperty("caption", "KWin Manager — Dolphin")
check("own windows: only exact titles are excluded", not acall("isExcluded", C).toBool() and acall("isEligible", C).toBool())
C.setProperty("caption", "KWin Manager")
check("own windows: the overlay title is excluded", acall("isExcluded", C).toBool())
C.setProperty("caption", "konsole window")
C.setProperty("managed", False)
check("own windows: KWin's internal (not managed) windows are excluded", acall("isExcluded", C).toBool())
C.setProperty("managed", True)
C.setProperty("popupWindow", True)
check("tool tips / pop-ups are no app windows", acall("isExcluded", C).toBool() and not tcall("tileable", C).toBool())
C.setProperty("popupWindow", False)
C.setProperty("closeable", False); C.setProperty("minimizable", False)
check("windows that can neither close nor minimize are left alone", acall("isExcluded", C).toBool())
C.setProperty("closeable", True); C.setProperty("minimizable", True)
C.setProperty("minimized", True)
# own layouts reach the tiling layout list as soon as they are saved
def choices(): return J.property("tiling").property("layoutChoices").property("length").toInt()
n0 = choices(); LM = J.property("layoutModel")
LM.property("append").callWithInstance(LM, [eng.toScriptValue({"uid": "ltest", "name": "Test", "shown": True,
    "tree": '{"t":"s","d":"v","r":0.5,"a":{"t":"z"},"b":{"t":"z"}}'})])
part_call("layouts", "saveLayouts"); wait(50)
check("tiling: a saved own layout is offered at once", choices() == n0 + 1, (n0, choices()))
LM.property("remove").callWithInstance(LM, [LM.property("count").toInt() - 1])
part_call("layouts", "saveLayouts"); wait(50)
check("tiling: a removed own layout is gone at once", choices() == n0, (n0, choices()))
# Q10.8: KWin's own tiles (experimental) are switched off once for everyone
cfg("tuneVersion", 3); cfg("tileKwinTiles", True); qcall("migrateTune")
check("update 4: KWin's own tiles off once, done flag set", cfg("tileKwinTiles") is False and cfg("tuneVersion") == 5,
      (cfg("tileKwinTiles"), cfg("tuneVersion")))
cfg("tuneVersion", 4); cfg("thumbWidth", 72); cfg("slideDistance", 12); qcall("migrateTune")
check("update 5: old default sizes of the snap bar get the new ones",
      cfg("thumbWidth") == 96 and cfg("slideDistance") == 24, (cfg("thumbWidth"), cfg("slideDistance")))
cfg("tuneVersion", 4); cfg("thumbWidth", 104); cfg("slideDistance", 30); qcall("migrateTune")
check("update 5: sizes the user set stay", cfg("thumbWidth") == 104 and cfg("slideDistance") == 30)
cfg("thumbWidth", 96); cfg("slideDistance", 24)
cfg("tileKwinTiles", True); qcall("migrateTune")
check("update 4 only once: switched on again it stays on", cfg("tileKwinTiles") is True)
cfg("tileKwinTiles", False)
bad = [e for e in errs if "kirigami" not in e.lower() and "ksvg" not in e.lower() ]
check("no QML errors", not bad, bad[:5])
print("\n%d/%d checks passed" % (sum(results), len(results)))
