"""Window Picker: after a snap the free room offers the other windows. A click
fills the room, a part (half of it) can be chosen by dragging; one window left
fills the rest by itself, two or more are offered again."""
import os, sys
from PySide6.QtCore import QTimer, QEventLoop, QUrl, QRectF
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "..", "package", "contents", "ui", "main.qml")
CFG = os.environ["XDG_CONFIG_HOME"]
try: os.remove(CFG + "/kwinmanager.ini")
except FileNotFoundError: pass
app = QGuiApplication(sys.argv)
eng = QQmlApplicationEngine()
eng.addImportPath(os.path.join(HERE, "mock"))
eng.load(QUrl.fromLocalFile(UI))
from PySide6.QtQuick import QQuickItem as _QI
boot = eng.rootObjects()[0]; root = boot.findChild(_QI, "kwinmanager") or boot
J = eng.newQObject(root)
ws = eng.singletonInstance("org.kde.kwin", "Workspace")
A, B, C, D = ws.property("testWin"), ws.property("otherWin"), ws.property("thirdWin"), ws.property("fourthWin")
results = []
def check(name, ok, info=""):
    results.append(bool(ok)); print(("PASS " if ok else "FAIL ") + name + ("  " + str(info) if not ok else ""))
def wait(ms):
    loop = QEventLoop(); QTimer.singleShot(ms, loop.quit); loop.exec()
def cfg(k, v): J.property("settings").setProperty(k, v)
def geo(w):
    r = w.property("frameGeometry"); return (round(r.x()), round(r.y()), round(r.width()), round(r.height()))
P = J.property("drag").property("picker")
def p(name): return P.property(name).toVariant()
def call(name, *a): return P.property(name).callWithInstance(P, list(a))
def cmd(action):
    c = J.property("commands"); c.property("runAction").callWithInstance(c, [action]); wait(150)
def titles(): return [c["title"] for c in p("cards")]
def reset(wins):
    call("close"); wait(600)               # the holder of the last snap is done
    J.property("snaps").property("clear").callWithInstance(J.property("snaps"), [])
    for w, g in zip((A, B, C, D), ((400, 300, 800, 500), (100, 100, 600, 400), (1300, 800, 500, 200), (200, 200, 700, 500))):
        w.setProperty("maximized", False); w.setProperty("minimized", False); w.setProperty("closed", False)
        w.setProperty("frameGeometry", QRectF(*g))
    ws.setProperty("stackingOrder", wins); ws.setProperty("activeWindow", A); wait(80)
for k, v in dict(windowGap=0, edgeMargin=0, tileEnabled=False, magnetEnabled=False, swapEnabled=False).items(): cfg(k, v)
wait(400)

reset([C, B, A])
cmd("KWinManagerRight")
check("after a snap by key the picker opens", p("open") is True)
check("it shows the free left half", p("free") == {"x": 0, "y": 32, "width": 960, "height": 1048}, p("free"))
check("it offers the two other windows, newest first", len(p("cards")) == 2 and titles()[0].startswith("kate") is False, titles())
call("choose", 0, P.property("free"), "all"); wait(150)
check("a click fills the whole free half", geo(B) == (0, 32, 960, 1048), geo(B))
check("no room left: the picker closes", p("open") is False)

reset([C, B, A])
cmd("KWinManagerRight")
top = eng.evaluate("({x: 0, y: 32, width: 960, height: 524})")
call("choose", 0, top, "first"); wait(200)
check("dragged into the top part: the top-left quarter", geo(B) == (0, 32, 960, 524), geo(B))
check("one window left: it fills the bottom-left quarter by itself", geo(C) == (0, 556, 960, 524), geo(C))
check("everything placed: the picker closes", p("open") is False)

reset([D, C, B, A])
cmd("KWinManagerRight")
check("three windows to choose from", len(p("cards")) == 3, titles())
call("choose", 0, top, "first"); wait(200)
check("two left: the picker opens again in the bottom-left quarter",
      p("open") is True and p("free") == {"x": 0, "y": 556, "width": 960, "height": 524} and len(p("cards")) == 2,
      (p("open"), p("free"), titles()))
call("close"); wait(50)

reset([D, C, B, A])
D.setProperty("frameGeometry", QRectF(0, 32, 300, 400))     # touches the left edge, not snapped
cmd("KWinManagerRight")
check("a window that only touches an edge leaves the room free", p("free") == {"x": 0, "y": 32, "width": 960, "height": 1048}, p("free"))
check("... and is offered as a card", any(t.startswith("dolphin") for t in titles()) and len(p("cards")) == 3, titles())
call("close")
reset([D, C, B, A])
cmd("KWinManagerLeft"); call("close")                       # B... A on the left half
c = J.property("commands"); ws.setProperty("activeWindow", B); cmd("KWinManagerBottomRight")
call("close")
B.setProperty("frameGeometry", QRectF(100, 100, 600, 400))   # Wayland: B has not moved yet
call("offer", eng.newQObject(B), None); wait(50)
check("Wayland: the room comes from where windows go, not where they are drawn",
      p("free") == {"x": 960, "y": 32, "width": 960, "height": 524}, p("free"))
call("close")
reset([C, B, A])
C.setProperty("minimized", True)
cmd("KWinManagerRight")
check("a minimized window is offered too", any(t.startswith("konsole") for t in titles()), titles())
i = [n for n, t in enumerate(titles()) if t.startswith("konsole")][0]
call("choose", i, P.property("free"), "all"); wait(150)
check("... and shows up again in its place", C.property("minimized") is False and geo(C) == (0, 32, 960, 1048), geo(C))

reset([C, B, A])
cmd("KWinManagerRight")
call("closeWindow", 0); wait(50)
check("X closes the real window the normal way", B.property("closed") is True)
check("... the card stays until KWin says the window is gone", len(p("cards")) == 2)
ws.property("closeWin").call if False else None
WS = eng.newQObject(ws); WS.property("closeWin").callWithInstance(WS, [eng.newQObject(B)]); wait(50)
check("window gone: its card goes", len(p("cards")) == 1, titles())
WS.property("addWin").callWithInstance(WS, [eng.newQObject(B)])
call("close")

reset([C, B, A])
cfg("pickerKeys", False); cmd("KWinManagerRight")
check("'also after snapping by key' off: no picker", p("open") is False)
cfg("pickerKeys", True); cfg("pickerEnabled", False); cmd("KWinManagerLeft")
check("Window Picker off: never shows", p("open") is False)
cfg("pickerEnabled", True)

reset([C, B, A])
cmd("KWinManagerRight")
J.property("drag").property("beginDrag").callWithInstance(J.property("drag"), [eng.newQObject(B)]); wait(50)
check("grabbing another window ends the picker", p("open") is False)

reset([C, B, A])
A.setProperty("frameGeometry", QRectF(0, 32, 1920, 1048))
call("offer", eng.newQObject(A), None, True); wait(50)
check("maximized: no picker by default", p("open") is False)
cfg("pickerMax", True); cfg("pickerMaxSide", 2)
call("offer", eng.newQObject(A), None, True); wait(50)
check("maximized + switch on: the picker on the chosen side (bottom)", p("open") is True and p("free") == {"x": 0, "y": 556, "width": 1920, "height": 524}, p("free"))
call("choose", 0, P.property("free"), "all"); wait(150)
check("... a chosen window there puts the maximized one into the other half", geo(A) == (0, 32, 1920, 524) and geo(B) == (0, 556, 1920, 524), (geo(A), geo(B)))
call("close"); cfg("pickerMax", False); cfg("pickerMaxSide", 0)
print("%d/%d checks passed" % (sum(results), len(results)))
sys.stdout.flush(); os._exit(0 if all(results) else 1)
