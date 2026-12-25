"""Checks the features that work without the snap bar: screen edges (with smart
fill and push delay), the window magnet (moving and resizing), keyboard actions
and assigning keys through the kglobalaccel D-Bus API (mocked)."""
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
warns = []
eng.warnings.connect(lambda ws: [warns.append(w.toString()) for w in ws])
from kwinsim import workspace_first
# Plasma 6.6 and older: a key somebody has is refused (6.7+: see test_known.py)
workspace_first(eng).setProperty("keysExclusive", True)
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
win = ws.property("testWin")
other = ws.property("otherWin")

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
def geo(w=win):
    g = w.property("frameGeometry"); return (round(g.x()), round(g.y()), round(g.width()), round(g.height()))
def setgeo(w, x, y, wd, h): w.setProperty("frameGeometry", QRectF(x, y, wd, h))
PARTS = ("bar", "edges", "swap", "magnet", "quick", "editor", "adapter", "layouts", "kde", "deco", "drag", "commands")
def prop(k):
    v = root.property(k)
    if v is not None:
        return v
    for p in PARTS:
        part = J.property(p)
        if part.isUndefined() or part.isNull():
            continue
        jv = part.property(k)
        if not jv.isUndefined():
            return jv.toVariant()
    return None
def call(obj, name, *args):
    return obj.property(name).callWithInstance(obj, list(args))

wait(300)
cfg("layoutsJson", ""); part_call("layouts", "loadLayouts")

# ------------------------------------------------------------------ dragging
def drag(points, settle=150, drop=True, grab=(400, 17)):
    """Moves the window so that its title bar point `grab` follows the cursor."""
    x0, y0 = points[0]
    win.setProperty("move", True)
    ws.setProperty("cursorPos", QPoint(x0, y0))
    g = geo()
    setgeo(win, x0 - grab[0], y0 - grab[1], g[2], g[3])
    win.interactiveMoveResizeStarted.emit(); wait(30)
    for (x, y) in points[1:]:
        g = geo()
        setgeo(win, x - grab[0], y - grab[1], g[2], g[3])
        ws.setProperty("cursorPos", QPoint(x, y))
        win.interactiveMoveResizeStepped.emit(win.property("frameGeometry"))
        wait(15)
    wait(settle)
    state = (prop("edgeActive"), prop("previewVisible"), prop("barState"))
    if drop:
        win.setProperty("move", False)
        win.interactiveMoveResizeFinished.emit()
        wait(120)
    return state

def reset(w=800, h=500):
    J.property("drag").setProperty("pendingWin", QJSValue(QJSValue.SpecialValue.NullValue))
    wait(300)                      # let a running re-apply of the last snap finish
    win.setProperty("maximized", False)
    setgeo(win, 400, 300, w, h)
    setgeo(other, 1300, 300, 500, 400)
    part_call("snaps", "clear")
    J.property("drag").setProperty("pendingWin", QJSValue(QJSValue.SpecialValue.NullValue))
    wait(80)

AREA = (0, 32, 1920, 1048)

# 1 left edge -> left half (snap bar on as well)
reset()
st = drag([(900, 500), (500, 520), (100, 540), (1, 540)])
check("left edge: edge active + preview", st[0] == "left" and st[1], st)
check("left edge snaps to the left half", geo() == (0, 32, 960, 1048), geo())

# 2 right edge
reset(); drag([(900, 500), (1600, 520), (1918, 540)])
check("right edge snaps to the right half", geo() == (960, 32, 960, 1048), geo())

# 3 corner -> quarter
reset(); drag([(900, 500), (300, 200), (1, 1)])
check("top-left corner gives a quarter", geo() == (0, 32, 960, 524), geo())
reset(); drag([(900, 500), (1600, 900), (1918, 1078)])
check("bottom-right corner gives a quarter", geo() == (960, 556, 960, 524), geo())

# 4 top edge -> maximize (cursor above the bar, no zone hovered)
reset(); drag([(900, 500), (950, 200), (960, 60), (960, 1)])
check("top edge maximizes", win.property("maximized") and geo() == AREA, (geo(), win.property("maximized")))

# 5 smart fill: a window in the bottom-left quarter -> top edge gives the top half
reset(); setgeo(other, 0, 556, 960, 524)
drag([(900, 400), (950, 200), (960, 60), (960, 1)])
check("smart fill: top edge with a window at the bottom gives the top half", geo() == (0, 32, 1920, 524), geo())
check("smart fill: not maximized", not win.property("maximized"))
reset(); setgeo(other, 0, 556, 960, 524)
drag([(900, 400), (900, 900), (960, 1079)])
check("smart fill: bottom edge leaves the bottom-left window uncovered", geo() == (960, 556, 960, 524), geo())
reset(); setgeo(other, 0, 556, 960, 524); cfg("edgeSmart", False)
drag([(900, 400), (950, 200), (960, 60), (960, 1)])
check("smart fill off: top edge maximizes anyway", win.property("maximized"), geo())
cfg("edgeSmart", True)

# 6 the edge switches are gone: every edge always works, the top edge maximizes
check("no edge option settings left", J.property("settings").property("edgeTop").isUndefined())
reset(); drag([(900, 500), (950, 200), (960, 60), (960, 1)])
check("top edge always maximizes", win.property("maximized"), geo())

# 7 push delay
cfg("edgeDelay", 400); reset()
st = drag([(900, 500), (100, 540), (1, 540)], settle=100, drop=False)
early = st[0]
wait(450)
late = prop("edgeActive")
win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(100)
check("push delay: not active right away, active after the delay", early == "" and late == "left", (early, late))
cfg("edgeDelay", 60)

# 8 independent switches
reset(); cfg("edgeEnabled", False)
drag([(900, 500), (100, 540), (1, 540)])
check("screen edges off: nothing happens at the left edge", geo()[2] == 800, geo())
cfg("edgeEnabled", True); cfg("snapEnabled", False); reset()
st = drag([(900, 500), (960, 60), (960, 20), (100, 540), (1, 540)])
check("snap bar off: bar never opens", st[2] == 0, st)
check("snap bar off: screen edges still work", geo() == (0, 32, 960, 1048), geo())
cfg("snapEnabled", True)

# 9 preview color switch
cfg("previewAccent", False); wait(30)
check("accent off is stored", cfg("previewAccent") is False)
cfg("previewAccent", True)

# 10 window magnet while moving: right edge comes within 10 px of the other window
reset(); cfg("edgeEnabled", True)
# window 800 wide; grab x=400 -> right edge = cursor + 400; other starts at 1300
# a fast fling passes the other window's edge (no sticking)
st = drag([(700, 500), (850, 500), (890, 500), (1000, 500)], drop=False)
g_fast = geo()
win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(100)
check("magnet: a fast move passes the edge", g_fast[0] + g_fast[2] > 1300, g_fast)
reset(); cfg("edgeEnabled", True)
# slowing down near it: it snaps
st = drag([(700, 500), (800, 500), (840, 500), (860, 500), (875, 500), (885, 500), (890, 500)], drop=False)
g_mid = geo()
win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(100)
check("magnet: right edge sticks to the other window while moving", g_mid[0] + g_mid[2] == 1300, g_mid)
check("magnet: the stuck position is kept after dropping", geo()[0] + geo()[2] == 1300, geo())
reset(); cfg("magnetEnabled", False)
drag([(700, 500), (890, 500)])
check("magnet off: window stays where it was dropped", geo()[0] + geo()[2] == 1290, geo())
cfg("magnetEnabled", True)
reset(); cfg("windowGap", 8); cfg("magnetGap", True)
drag([(700, 500), (885, 500)])
check("magnet with gap keeps 8 px distance", geo()[0] + geo()[2] == 1292, geo())
cfg("windowGap", 0); cfg("magnetGap", False)
reset(); cfg("magnetDistance", 4)
drag([(700, 500), (890, 500)])
check("magnet: a smaller snap distance does not catch 10 px", geo()[0] + geo()[2] == 1290, geo())
cfg("magnetDistance", 16)
# screen edge
reset(); drag([(700, 500), (405, 500)])           # grab x=400 -> left edge 5 px from the screen edge
check("magnet: sticks to the screen edge", geo()[0] == 0, geo())
reset(); drag([(700, 500), (930, 500)])           # right edge 30 px inside the other window
check("magnet: resistance holds the window at the other one", geo()[0] + geo()[2] == 1300, geo())
reset(); drag([(700, 500), (1100, 500)])          # a fast jump 200 px into the other window
check("magnet: a fast move does not tear the window through", geo()[0] + geo()[2] == 1300, geo())
reset(); drag([(700, 500), (960, 500), (962, 500)], settle=0, drop=False); wait(700)
drag_step = lambda x: (setgeo(win, x - 400, 483, 800, 500), ws.setProperty("cursorPos", QPoint(x, 500)), win.interactiveMoveResizeStepped.emit(win.property("frameGeometry")))
drag_step(963); wait(30); win.setProperty("move", False); win.interactiveMoveResizeFinished.emit(); wait(120)
check("magnet: pushing past the resistance for a moment lets go", geo()[0] + geo()[2] == 1363, geo())
reset(); drag([(700, 500), (1000, 500), (850, 500), (1000, 500), (850, 500), (1000, 500)])
check("magnet: shaking lets go at once", geo()[0] + geo()[2] == 1400, geo())
reset(); drag([(700, 500), (1000, 500), (800, 500)])
check("magnet: pulling back frees the window", geo()[0] + geo()[2] == 1200, geo())
reset(); cfg("magnetResist", 0); drag([(700, 500), (930, 500)])
check("magnet: resistance 0 lets windows overlap", geo()[0] + geo()[2] == 1330, geo())
cfg("magnetResist", 48)

# 11 magnet while resizing (right edge dragged towards the other window)
reset()
win.setProperty("move", False); win.setProperty("resize", True)
win.interactiveMoveResizeStarted.emit(); wait(20)
setgeo(win, 400, 300, 890, 500); win.interactiveMoveResizeStepped.emit(win.property("frameGeometry")); wait(20)
mid = geo()
win.setProperty("resize", False); win.interactiveMoveResizeFinished.emit(); wait(60)
check("magnet while resizing: KWin keeps the window live, the edge sticks on release", mid == (400, 300, 890, 500) and geo() == (400, 300, 900, 500), (mid, geo()))

# 11b sticky edges: the touching window follows while resizing
def resize_steps(rects, finish=True):
    win.setProperty("move", False); win.setProperty("resize", True)
    win.interactiveMoveResizeStarted.emit(); wait(20)
    for r in rects:
        setgeo(win, *r); win.interactiveMoveResizeStepped.emit(win.property("frameGeometry")); wait(15)
    mid = (geo(), ogeo())
    if finish:
        win.setProperty("resize", False); win.interactiveMoveResizeFinished.emit(); wait(60)
    return mid
def ogeo():
    g = other.property("frameGeometry"); return (round(g.x()), round(g.y()), round(g.width()), round(g.height()))
reset(); setgeo(other, 1200, 300, 500, 400)
mid = resize_steps([(400, 300, 850, 500), (400, 300, 900, 500)])
check("sticky: neighbour's left edge follows live", mid[1] == (1300, 300, 400, 400), mid)
check("sticky: neighbour keeps its new size after release", ogeo() == (1300, 300, 400, 400), ogeo())
check("sticky: neighbour opacity untouched", abs(other.property("opacity") - 1) < 0.01)
reset(); setgeo(other, 1210, 300, 500, 400); cfg("windowGap", 10)
resize_steps([(400, 300, 700, 500)])
check("sticky: the gap between the windows is kept", ogeo() == (1110, 300, 600, 400), ogeo())
cfg("windowGap", 0)
reset(); setgeo(other, 400, 800, 500, 280)
resize_steps([(300, 300, 900, 500)])
check("sticky: stacked windows keep their left edges in line", ogeo() == (300, 800, 600, 280), ogeo())
reset(); setgeo(other, 400, 800, 500, 280); cfg("stickyAligned", False)
resize_steps([(300, 300, 900, 500)])
check("sticky: in-line edges can be switched off", ogeo() == (400, 800, 500, 280), ogeo())
cfg("stickyAligned", True)
reset(); setgeo(other, 1200, 300, 500, 400)
resize_steps([(400, 300, 1250, 500)])
check("sticky: neighbour is not squeezed below its minimum", ogeo()[2] >= 50 and ogeo()[0] + ogeo()[2] == 1700, ogeo())
reset(); setgeo(other, 1200, 300, 500, 400)
resize_steps([(400, 300, 1100, 500), (400, 300, 800, 500), (400, 300, 1100, 500), (400, 300, 800, 500), (400, 300, 1100, 500), (400, 300, 850, 500)])
check("sticky: shaking lets the neighbour go back", ogeo() == (1200, 300, 500, 400), ogeo())
reset(); setgeo(other, 1200, 300, 500, 400); cfg("stickyEnabled", False)
resize_steps([(400, 300, 900, 500)])
check("sticky off: neighbour stays", ogeo() == (1200, 300, 500, 400), ogeo())
cfg("stickyEnabled", True)
reset(); setgeo(other, 1200, 900, 500, 100)
resize_steps([(400, 300, 900, 500)])
check("sticky: windows that do not face each other are not linked", ogeo() == (1200, 900, 500, 100), ogeo())

# 11b2 three windows: a big one on the left, two stacked on the right
third = ws.property("thirdWin")
def tgeo():
    g = third.property("frameGeometry"); return (round(g.x()), round(g.y()), round(g.width()), round(g.height()))
reset(); third.setProperty("minimized", False)
setgeo(win, 960, 32, 960, 524); setgeo(other, 0, 32, 960, 1048); setgeo(third, 960, 556, 960, 524)
resize_steps([(740, 32, 1180, 524)])        # one fast jump of the shared edge to the left
check("sticky group: the big window follows a fast jump", ogeo() == (0, 32, 740, 1048), ogeo())
check("sticky group: the other small window follows as well", tgeo() == (740, 556, 1180, 524), tgeo())
reset(); setgeo(win, 0, 32, 960, 1048); setgeo(other, 960, 32, 960, 524); setgeo(third, 960, 556, 960, 524)
resize_steps([(0, 32, 1200, 1048)])
check("sticky group: resizing the big one moves both small ones", ogeo() == (1200, 32, 720, 524) and tgeo() == (1200, 556, 720, 524), (ogeo(), tgeo()))
reset(); setgeo(win, 0, 32, 960, 524); setgeo(other, 960, 32, 960, 524); setgeo(third, 0, 556, 960, 524)
resize_steps([(0, 32, 960, 700)])
check("sticky group: the window below follows the bottom edge", tgeo() == (0, 732, 960, 348), tgeo())
check("sticky group: the window beside keeps its bottom in line", ogeo() == (960, 32, 960, 700), ogeo())
reset(); setgeo(win, 960, 32, 960, 524); setgeo(other, 0, 32, 960, 1048); setgeo(third, 960, 556, 960, 524)
resize_steps([(700, 32, 1220, 524), (650, 32, 1270, 524), (600, 32, 1320, 524)])
check("sticky group: a fast resize in one direction never lets go", ogeo() == (0, 32, 600, 1048) and tgeo() == (600, 556, 1320, 524), (ogeo(), tgeo()))
third.setProperty("minimized", True)

# 11c hold at an edge to fill the free space up to the next window
reset(); setgeo(other, 0, 32, 640, 1048)
drag([(900, 500), (1500, 500), (1919, 500)], settle=250)
check("hold to fill: a short push gives the right half", geo() == (960, 32, 960, 1048), geo())
reset(); setgeo(other, 0, 32, 640, 1048)
drag([(900, 500), (1500, 500), (1919, 500)], settle=1000)
check("hold to fill: held longer it grows up to the other window", geo() == (640, 32, 1280, 1048), geo())
reset(); setgeo(other, 0, 32, 640, 1048); cfg("windowGap", 8)
drag([(900, 500), (1500, 500), (1919, 500)], settle=1000)
check("hold to fill: keeps the gap to the other window", geo()[0] == 648 and geo()[0] + geo()[2] == 1920 - 8 + 8 or geo()[0] == 648, geo())
cfg("windowGap", 0)
reset(); setgeo(other, 0, 32, 640, 1048); cfg("edgeFill", False)
drag([(900, 500), (1500, 500), (1919, 500)], settle=1000)
check("hold to fill off: stays at the half", geo() == (960, 32, 960, 1048), geo())
cfg("edgeFill", True)

# 11d KDE's own edge tiling and snap zones are paused, never written to kwinrc
opts = eng.singletonInstance("org.kde.kwin", "Options")
check("KDE edge tiling paused while running", opts.property("electricBorderMaximize") is False and opts.property("electricBorderTiling") is False)
check("KDE snap zones paused while the magnet is on", opts.property("windowSnapZone") == 0 and opts.property("borderSnapZone") == 0)
cfg("kdeEdgesOff", False); wait(50)
check("switch off: KDE's edge tiling is back", opts.property("electricBorderMaximize") is True and opts.property("electricBorderTiling") is True)
cfg("kdeEdgesOff", True); wait(50)
# P1: only automatic tiling on (snap bar and edges off) -> KDE's edge tiling stays paused
cfg("snapEnabled", False); cfg("edgeEnabled", False); cfg("tileEnabled", False); wait(50)
check("P1: nothing of ours on -> KDE's edge tiling back", opts.property("electricBorderTiling") is True)
cfg("tileEnabled", True); wait(50)
check("P1: tiling switched on -> KDE's edge tiling paused again", opts.property("electricBorderTiling") is False)
cfg("snapEnabled", True); cfg("edgeEnabled", True); wait(50)
opts.setProperty("windowSnapZone", 20); wait(400)          # KWin reloaded its settings
check("KWin reload: paused again", opts.property("windowSnapZone") == 0, opts.property("windowSnapZone"))
cfg("magnetEnabled", False); wait(50)
check("magnet off: KDE's snap zones are back with the new value", opts.property("windowSnapZone") == 20 and opts.property("borderSnapZone") == 10, (opts.property("windowSnapZone"), opts.property("borderSnapZone")))
cfg("magnetEnabled", True); wait(50)
call(J.property("kde"), "restoreKdeOptions")
check("unloading restores KDE's values", opts.property("electricBorderMaximize") is True and opts.property("windowSnapZone") == 20)
call(J, "applyKdeOverrides")

# 12 keyboard actions
reset(); ws.setProperty("activeWindow", win)
part_call("commands", "runAction", "KWinManagerRight"); wait(50)
check("key action: right half", geo() == (960, 32, 960, 1048), geo())
part_call("commands", "runAction", "KWinManagerTopLeft"); wait(50)
check("key action: top-left quarter", geo() == (0, 32, 960, 524), geo())
part_call("commands", "runAction", "KWinManagerThirdCenter"); wait(50)
check("key action: center third", geo() == (640, 32, 640, 1048), geo())
part_call("commands", "runAction", "KWinManagerRestore"); wait(50)
check("key action: restore gives back 800x500", geo()[2:] == (800, 500), geo())
part_call("commands", "runAction", "KWinManagerMaximize"); wait(50)
check("key action: maximize", win.property("maximized") is True)
cfg("keysEnabled", False); reset()
part_call("commands", "runAction", "KWinManagerLeft"); wait(50)
check("keys off: actions do nothing", geo() == (400, 300, 800, 500), geo())
cfg("keysEnabled", True)
part_call("commands", "runAction", "KWinManagerToggleMagnet"); wait(20)
check("key action toggles the magnet", cfg("magnetEnabled") is False)
part_call("commands", "runAction", "KWinManagerToggleMagnet"); wait(20)

# 13 shortcuts through kglobalaccel (mock)
svc = J.property("shortcuts")
def keys(a):
    v = svc.property("keys").property(a).toVariant()
    return [int(x) for x in v] if v else []
CTRL, ALT, META, LEFT = 0x04000000, 0x08000000, 0x10000000, 0x01000012
call(J.property("editor"), "openSettings"); wait(600)
check("default keys are read back (Ctrl+Alt+Left)", keys("KWinManagerLeft") == [CTRL | ALT | LEFT], keys("KWinManagerLeft"))
check("a default key taken elsewhere stays empty", keys("KWinManagerThirdCenter") == [], keys("KWinManagerThirdCenter"))

page = [o for o in root.findChildren(object) if o.metaObject().className().startswith("SettingsPage")][0]
P = eng.newQObject(page)
act = J.property("shortcuts")  # same object
left = eng.evaluate("(function(){return null})")
# assign Meta+Left (taken by KDE's quick tiling) -> conflict
call(P, "assignKey", eng.toScriptValue({"id": "KWinManagerLeft", "text": "Snap to the left half", "group": "halves", "key": "Left", "num": "Num+4"}), META | LEFT)
wait(400)
conf = P.property("conflicts").toVariant()
check("taken key is reported as conflict", len(conf) == 1 and conf[0]["owners"][0]["name"] == "Quick Tile Window to the Left", conf)
check("conflicting key was not assigned, the old key stays until you decide", keys("KWinManagerLeft") == [CTRL | ALT | LEFT], keys("KWinManagerLeft"))
call(P, "takeOverAll"); wait(500)
check("take over: our action gets Meta+Left", keys("KWinManagerLeft") == [META | LEFT], keys("KWinManagerLeft"))
table = ws.property("shortcutTable").toVariant() if hasattr(ws.property("shortcutTable"), "toVariant") else ws.property("shortcutTable")
check("take over: KDE's quick tile lost the key", table["kwin/Quick Tile Window to the Left"] == [], table["kwin/Quick Tile Window to the Left"])

# apply the keypad scheme
schemes = eng.evaluate("(function(){ return 0; })")
call(P, "applyScheme", eng.toScriptValue({"id": "keypad", "text": "x", "mods": CTRL | ALT, "keypad": True}))
wait(1500)
check("keypad scheme: left half is Ctrl+Alt+Num+4", keys("KWinManagerLeft") == [CTRL | ALT | 0x20000000 | 0x34], keys("KWinManagerLeft"))
check("keypad scheme: thirds keep their keys", keys("KWinManagerThirdLeft") == [CTRL | ALT | 0x44], keys("KWinManagerThirdLeft"))
check("scheme is remembered", cfg("keyScheme") == "keypad", cfg("keyScheme"))
call(P, "assignKey", eng.toScriptValue({"id": "KWinManagerCenter", "text": "Center the window", "group": "window", "key": "C", "num": "Num+0"}), 0)
wait(300)
check("remove a key", keys("KWinManagerCenter") == [], keys("KWinManagerCenter"))

# D-Bus failure is handled
ws.setProperty("dbusBroken", True)
call(svc, "read", "KWinManagerLeft", "x"); wait(200)
check("service not answering is detected", svc.property("available").toBool() is False)
ws.setProperty("dbusBroken", False)

bad = [w for w in warns if "ksvg" not in w and "kirigami" not in w.lower() and "ThemeIcon" not in w]
check("no QML warnings", not bad, bad[:5])
print("\n%d/%d checks passed" % (sum(results), len(results)))
app.quit()
