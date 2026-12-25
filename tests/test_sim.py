"""R1.1: the KWin stand-in can play the awkward sequences a real KWin produces;
the script survives each of them (back to idle, no QML errors)."""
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
sim = Sim(eng, ws, wait)
drag = lambda: J.property("drag")
def phase(): return drag().property("phase").toString()
def idle(): return phase() in ("idle", "placing") and not drag().property("dragWin").toVariant()
cfg("tileEnabled", False); cfg("swapOwnDepth", False)
def place():
    sim.set_geo(A, 0, 32, 960, 1048); sim.set_geo(B, 960, 32, 960, 1048); sim.set_geo(C, 1700, 900, 200, 150)
    ws.setProperty("stackingOrder", [C, B, A])

# the stand-in itself
place()
sim.press(A, 300, 50); check("sim: press -> moving", phase() == "moving", phase())
sim.move(A, 500, 300, lag=True); check("sim: a lagging step still ends at the new place", sim.geo(A)[0] == 200, sim.geo(A))
sim.step_twice(A); sim.cursor_only(520, 310)
sim.release(A); check("sim: release -> idle", idle(), phase())
w2 = sim.wrapper(A)
check("sim: a wrapper is another object for the same window", w2 is not A and w2.property("internalId") == A.property("internalId"))
sim.second_screen()
check("sim: second screen there", len(ws.property("screens").toVariant() if hasattr(ws.property("screens"), "toVariant") else ws.property("screens")) == 2)
sim.no_second_screen()

# the script survives every awkward case
place(); sim.drag(A, [(300, 50), (600, 400), (900, 500)], lag=True)
check("survives: lagging steps", idle())
place(); sim.press(A, 300, 50); sim.move(A, 600, 400); sim.step_twice(A); sim.step_twice(A); sim.release(A)
check("survives: doubled steps", idle())
place(); sim.press(A, 300, 50); sim.cursor_only(700, 400); sim.cursor_only(900, 500); sim.release(A)
check("survives: cursor moves without window steps", idle())
place(); sim.press(A, 300, 50); sim.move(A, 600, 400); sim.close(A); sim.release(A)
check("survives: window closed in the middle of a drag", idle()); sim.reopen(A)
place(); sim.press(A, 300, 50); sim.move(A, 600, 400)
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(200); sim.release(A)
check("survives: mode switched in the middle of a drag", idle())
part_call("commands", "runAction", "KWinManagerModeSwitch"); wait(200)
place(); sim.second_screen()
sim.drag(A, [(300, 50)] + [(300 + 40 * i, 50 + 4 * i) for i in range(1, 60)], rest=200)
check("survives: drag over to the second screen", idle() and sim.geo(A)[0] >= 1920 - 300, sim.geo(A))
sim.no_second_screen()
bad = [e for e in errs if "kirigami" not in e.lower() and "ksvg" not in e.lower()]
check("no QML errors", not bad, bad[:5])
print("\n%d/%d checks passed" % (sum(results), len(results)))
sys.exit(0 if all(results) else 1)
